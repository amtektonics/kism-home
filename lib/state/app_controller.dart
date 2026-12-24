import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/group.dart';
import '../models/person.dart';
import '../models/task.dart';
import '../petdb/client.dart';
import '../petdb/discovery.dart';
import '../petdb/errors.dart';
import '../petdb/maintenance_api.dart';
import '../platform/kiosk.dart';
import 'session_store.dart';

class AppController extends ChangeNotifier {
  AppController({SessionStore? store}) : _store = store ?? SessionStore();

  final SessionStore _store;

  bool ready = false;
  bool busy = false;
  String? error;
  String? baseUrl;
  String? username;
  bool kioskMode = false;
  String kioskPin = '1234';
  bool adminUnlocked = false;
  int? displayGroupId;

  List<MaintenanceTask> openTasks = const [];
  List<MaintenanceTask> completedTasks = const [];
  List<Person> people = const [];
  List<PersonGroup> groups = const [];
  List<DiscoveredServer> discovered = const [];

  PetDbClient? _client;
  MaintenanceApi? _api;
  StoredSession? _session;
  Timer? _refreshTimer;

  bool get isConfigured => baseUrl != null && baseUrl!.isNotEmpty;
  bool get isLoggedIn => _session != null && _client?.token != null;
  bool get showAdmin => !kioskMode || adminUnlocked;

  List<MaintenanceTask> get visibleOpenTasks => openTasks
      .where((task) => taskVisibleForGroup(task.groupId, displayGroupId))
      .toList();

  List<MaintenanceTask> get visibleCompletedTasks => completedTasks
      .where((task) => taskVisibleForGroup(task.groupId, displayGroupId))
      .toList();

  GlanceBoard glance([DateTime? now]) =>
      groupOpenTasks(visibleOpenTasks, now ?? DateTime.now());

  GlanceBoard adminBoard([DateTime? now]) =>
      groupOpenTasks(openTasks, now ?? DateTime.now());

  String get displayGroupLabel => groupLabel(displayGroupId, groups);

  String taskGroupLabel(MaintenanceTask task) => groupLabel(task.groupId, groups);

  List<Person> peopleForTask(MaintenanceTask task) {
    final groupId = task.groupId ?? displayGroupId;
    if (groupId == null) return people;
    final matched = people.where((person) => person.groupIds.contains(groupId)).toList();
    return matched.isEmpty ? people : matched;
  }

  Future<void> start() async {
    baseUrl = await _store.readUrl();
    kioskMode = await _store.readKioskMode();
    kioskPin = await _store.readKioskPin();
    displayGroupId = await _store.readDisplayGroupId();
    await applyKioskChrome(kioskMode);
    final session = await _store.readSession();
    if (isConfigured && session != null) {
      try {
        await _connectWithSession(session);
        await refresh();
        _startRefreshTimer();
      } on PetDbAuthException {
        await logout();
      } catch (err) {
        error = err.toString();
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> saveUrl(String url) async {
    final normalized = PetDbClient.normalizeBaseUrl(url);
    if (normalized.isEmpty) {
      throw PetDbException(400, 'Enter the PetDB server address');
    }
    baseUrl = normalized;
    await _store.writeUrl(normalized);
    notifyListeners();
  }

  Future<void> discover() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      discovered = await discoverPetDb();
      if (discovered.isEmpty) {
        error = 'No PetDB servers answered. You can enter the address, or try the hotspot at $petDbHotspotUrl.';
      }
    } catch (err) {
      error = 'Discovery failed: $err';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> login(String user, String password) async {
    if (!isConfigured) {
      throw PetDbException(400, 'Set the PetDB server address first');
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      _client?.close();
      final client = PetDbClient(baseUrl: baseUrl!);
      final result = await client.login(user, password);
      final session = StoredSession(
        token: result.token,
        username: user,
        password: password,
        expiresAt: result.expiresAt,
      );
      await _store.writeSession(session);
      await _connectWithSession(session, client: client);
      await refresh();
      _startRefreshTimer();
    } on PetDbException catch (err) {
      error = err.isRateLimited
          ? 'Too many login attempts. Wait ${err.retryAfter?.inSeconds ?? 60} seconds and try again.'
          : err.message;
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _refreshTimer?.cancel();
    _client?.close();
    _client = null;
    _api = null;
    _session = null;
    username = null;
    openTasks = const [];
    completedTasks = const [];
    people = const [];
    groups = const [];
    adminUnlocked = false;
    await _store.clearSession();
    notifyListeners();
  }

  Future<void> refresh() async {
    final api = _api;
    if (api == null) return;
    try {
      await api.ensureContract();
      openTasks = await api.openTasks();
      completedTasks = await api.completedTasks();
      people = await api.people();
      groups = await api.groups();
      error = null;
    } on PetDbAuthException {
      await logout();
      error = 'Sign in again';
    } catch (err) {
      error = err.toString();
    }
    notifyListeners();
  }

  Future<void> completeTask(MaintenanceTask task, String completedBy) async {
    await _runWrite(() => _api!.completeTask(id: task.id, completedBy: completedBy));
  }

  Future<void> createTask({
    required String name,
    String? notes,
    required DateTime dueAt,
    required bool isRepeat,
    int? intervalDays,
    int? groupId,
  }) async {
    await _runWrite(() => _api!.createTask(
          name: name,
          notes: notes,
          dueAt: dueAt,
          isRepeat: isRepeat,
          intervalDays: intervalDays,
          groupId: groupId,
        ));
  }

  Future<void> updateTask({
    required int id,
    required String name,
    String? notes,
    required DateTime dueAt,
    required bool isRepeat,
    int? intervalDays,
    int? groupId,
  }) async {
    await _runWrite(() => _api!.updateTask(
          id: id,
          name: name,
          notes: notes,
          dueAt: dueAt,
          isRepeat: isRepeat,
          intervalDays: intervalDays,
          groupId: groupId,
        ));
  }

  Future<void> addPerson(String name) async {
    await _runWrite(() => _api!.addPerson(name));
  }

  Future<void> deactivatePerson(Person person) async {
    await _runWrite(() => _api!.setPersonActive(person.id, false));
  }

  Future<void> createGroup(String name) async {
    await _runWrite(() => _api!.createGroup(name));
  }

  Future<void> deactivateGroup(PersonGroup group) async {
    await _runWrite(() => _api!.setGroupActive(group.id, false));
    if (displayGroupId == group.id) {
      await setDisplayGroupId(null);
    }
  }

  Future<void> setPersonGroups(Person person, List<int> groupIds) async {
    await _runWrite(() => _api!.setPersonGroups(person.id, groupIds));
  }

  Future<void> setDisplayGroupId(int? groupId) async {
    displayGroupId = groupId;
    await _store.writeDisplayGroupId(groupId);
    notifyListeners();
  }

  Future<void> setKioskMode(bool enabled) async {
    kioskMode = enabled;
    // Leaving kiosk unlocks admin. Turning kiosk back on must hide it again.
    adminUnlocked = !enabled;
    await _store.writeKioskMode(enabled);
    await applyKioskChrome(enabled);
    notifyListeners();
  }

  Future<void> setKioskPin(String pin) async {
    kioskPin = pin;
    await _store.writeKioskPin(pin);
    notifyListeners();
  }

  bool unlockAdmin(String pin) {
    if (pin == kioskPin) {
      adminUnlocked = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> authenticateKioskExit(String secret) async {
    final value = secret.trim();
    if (value.isEmpty) return false;
    if (value == kioskPin) return true;
    final session = _session;
    if (session != null && value == session.password) return true;
    if (session == null || baseUrl == null) return false;
    final client = PetDbClient(baseUrl: baseUrl!);
    try {
      await client.login(session.username, value);
      return true;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  Future<bool> exitKioskMode(String secret) async {
    if (!await authenticateKioskExit(secret)) return false;
    await setKioskMode(false);
    return true;
  }

  void lockAdmin() {
    if (!kioskMode) return;
    adminUnlocked = false;
    notifyListeners();
  }

  Future<void> _connectWithSession(
    StoredSession session, {
    PetDbClient? client,
  }) async {
    _client?.close();
    final next = client ?? PetDbClient(baseUrl: baseUrl!);
    next.token = session.token;
    next.expiresAt = session.expiresAt;
    next.reauthenticate = () async {
      final result = await next.login(session.username, session.password);
      final refreshed = StoredSession(
        token: result.token,
        username: session.username,
        password: session.password,
        expiresAt: result.expiresAt,
      );
      _session = refreshed;
      await _store.writeSession(refreshed);
    };
    _client = next;
    _api = MaintenanceApi(next);
    _session = session;
    username = session.username;
  }

  Future<void> _runWrite(Future<void> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      await refresh();
    } catch (err) {
      error = err.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 45), (_) {
      refresh();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _client?.close();
    super.dispose();
  }
}
