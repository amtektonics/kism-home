import '../models/person.dart';
import '../models/task.dart';
import 'client.dart';
import 'errors.dart';

class MaintenanceApi {
  MaintenanceApi(this.client);

  final PetDbClient client;

  static const requiredQueries = ['open_tasks', 'completed_tasks', 'active_people'];
  static const requiredFunctions = [
    'create_task',
    'update_task',
    'complete_task',
    'add_person',
    'set_person_active',
  ];

  Future<void> ensureContract() async {
    await client.loadCatalog();
    final missingQueries = requiredQueries
        .where((name) => !client.queryCatalog.contains(name))
        .toList();
    final publishedFunctions =
        client.functionCatalog.map((fn) => fn.name).toSet();
    final missingFunctions = requiredFunctions
        .where((name) => !publishedFunctions.contains(name))
        .toList();
    if (missingQueries.isEmpty && missingFunctions.isEmpty) return;
    final missing = [...missingQueries, ...missingFunctions].join(', ');
    throw PetDbException(
      404,
      'This PetDB is missing the maintenance schema ($missing). Publish the tables, queries, and functions from the petdb folder.',
    );
  }

  Future<List<MaintenanceTask>> openTasks() async {
    final rows = await client.queryAll('open_tasks');
    return rows.map(MaintenanceTask.fromRow).toList();
  }

  Future<List<MaintenanceTask>> completedTasks() async {
    final rows = await client.queryAll('completed_tasks');
    return rows.map(MaintenanceTask.fromRow).toList();
  }

  Future<List<Person>> people() async {
    final rows = await client.queryAll('active_people');
    return rows.map(Person.fromRow).toList();
  }

  Future<int> createTask({
    required String name,
    String? notes,
    required DateTime dueAt,
    required bool isRepeat,
    int? intervalDays,
  }) async {
    final rows = await client.callFunction('create_task', {
      'p_name': name,
      'p_notes': notes,
      'p_due_at': dueAt.toUtc().toIso8601String(),
      'p_is_repeat': isRepeat,
      'p_interval_days': isRepeat ? intervalDays : null,
    });
    return asInt(rows.first['id']);
  }

  Future<void> updateTask({
    required int id,
    required String name,
    String? notes,
    required DateTime dueAt,
    required bool isRepeat,
    int? intervalDays,
  }) async {
    await client.callFunction('update_task', {
      'p_id': id,
      'p_name': name,
      'p_notes': notes,
      'p_due_at': dueAt.toUtc().toIso8601String(),
      'p_is_repeat': isRepeat,
      'p_interval_days': isRepeat ? intervalDays : null,
    });
  }

  Future<void> completeTask({
    required int id,
    required String completedBy,
  }) async {
    await client.callFunction('complete_task', {
      'p_id': id,
      'p_completed_by': completedBy,
    });
  }

  Future<void> addPerson(String name) async {
    await client.callFunction('add_person', {'p_name': name});
  }

  Future<void> setPersonActive(int id, bool active) async {
    await client.callFunction('set_person_active', {
      'p_id': id,
      'p_active': active,
    });
  }
}
