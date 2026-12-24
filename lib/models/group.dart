import 'person.dart';

class PersonGroup {
  const PersonGroup({required this.id, required this.name});

  final int id;
  final String name;

  factory PersonGroup.fromRow(Map<String, dynamic> row) {
    return PersonGroup(
      id: asInt(row['id']),
      name: (row['name'] as String?)?.trim() ?? '',
    );
  }
}

class PersonGroupLink {
  const PersonGroupLink({required this.personId, required this.groupId});

  final int personId;
  final int groupId;

  factory PersonGroupLink.fromRow(Map<String, dynamic> row) {
    return PersonGroupLink(
      personId: asInt(row['person_id']),
      groupId: asInt(row['group_id']),
    );
  }
}

String groupLabel(int? groupId, List<PersonGroup> groups) {
  if (groupId == null) return 'All groups';
  for (final group in groups) {
    if (group.id == groupId) return group.name;
  }
  return 'Group $groupId';
}

bool taskVisibleForGroup(int? taskGroupId, int? filterGroupId) {
  if (filterGroupId == null) return true;
  return taskGroupId == null || taskGroupId == filterGroupId;
}
