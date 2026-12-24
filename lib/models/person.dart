class Person {
  const Person({
    required this.id,
    required this.name,
    this.groupIds = const [],
  });

  final int id;
  final String name;
  final List<int> groupIds;

  Person copyWith({List<int>? groupIds}) {
    return Person(
      id: id,
      name: name,
      groupIds: groupIds ?? this.groupIds,
    );
  }

  factory Person.fromRow(Map<String, dynamic> row) {
    return Person(
      id: asInt(row['id']),
      name: (row['name'] as String?)?.trim() ?? '',
    );
  }
}

int asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.parse(value);
  throw FormatException('Expected an integer, got $value');
}

int? asIntOrNull(Object? value) {
  if (value == null) return null;
  return asInt(value);
}

DateTime asDateTime(Object? value) {
  if (value is DateTime) return value.toUtc();
  if (value is String && value.isNotEmpty) {
    return DateTime.parse(value).toUtc();
  }
  throw FormatException('Expected a timestamp, got $value');
}

DateTime? asDateTimeOrNull(Object? value) {
  if (value == null) return null;
  return asDateTime(value);
}

bool asBool(Object? value) {
  if (value is bool) return value;
  if (value is String) {
    return value.toLowerCase() == 'true' || value == 't';
  }
  if (value is num) return value != 0;
  return false;
}
