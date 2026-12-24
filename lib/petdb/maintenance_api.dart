import '../models/group.dart';
import '../models/person.dart';
import '../models/task.dart';
import 'client.dart';
import 'errors.dart';

class MaintenanceApi {
  MaintenanceApi(this.client);

  final PetDbClient client;

  static const requiredQueries = [
    'open_tasks',
    'completed_tasks',
    'active_people',
    'active_groups',
    'person_group_links',
  ];
  static const requiredFunctions = [
    'create_task',
    'update_task',
    'complete_task',
    'add_person',
    'set_person_active',
    'create_group',
    'set_group_active',
    'set_person_groups',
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
    final links = await personGroupLinks();
    return rows.map(Person.fromRow).map((person) {
      final groupIds = links
          .where((link) => link.personId == person.id)
          .map((link) => link.groupId)
          .toList();
      return person.copyWith(groupIds: groupIds);
    }).toList();
  }

  Future<List<PersonGroup>> groups() async {
    final rows = await client.queryAll('active_groups');
    return rows.map(PersonGroup.fromRow).toList();
  }

  Future<List<PersonGroupLink>> personGroupLinks() async {
    final rows = await client.queryAll('person_group_links');
    return rows.map(PersonGroupLink.fromRow).toList();
  }

  Future<int> createTask({
    required String name,
    String? notes,
    required DateTime dueAt,
    required bool isRepeat,
    int? intervalDays,
    int? groupId,
  }) async {
    final rows = await client.callFunction('create_task', {
      'p_name': name,
      'p_notes': notes,
      'p_due_at': dueAt.toUtc().toIso8601String(),
      'p_is_repeat': isRepeat,
      'p_interval_days': isRepeat ? intervalDays : null,
      'p_group_id': groupId,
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
    int? groupId,
  }) async {
    await client.callFunction('update_task', {
      'p_id': id,
      'p_name': name,
      'p_notes': notes,
      'p_due_at': dueAt.toUtc().toIso8601String(),
      'p_is_repeat': isRepeat,
      'p_interval_days': isRepeat ? intervalDays : null,
      'p_group_id': groupId,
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

  Future<void> createGroup(String name) async {
    await client.callFunction('create_group', {'p_name': name});
  }

  Future<void> setGroupActive(int id, bool active) async {
    await client.callFunction('set_group_active', {
      'p_id': id,
      'p_active': active,
    });
  }

  Future<void> setPersonGroups(int personId, List<int> groupIds) async {
    await client.callFunction('set_person_groups', {
      'p_person_id': personId,
      'p_group_ids': '{${groupIds.join(',')}}',
    });
  }
}
