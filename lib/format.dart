DateTime dueInDays(int days, [DateTime? now]) {
  return (now ?? DateTime.now()).add(Duration(days: days));
}

String formatWhen(DateTime value) {
  final local = value.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final time = _time(local);
  if (day == today) return 'Today $time';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday $time';
  if (day == today.add(const Duration(days: 1))) return 'Tomorrow $time';
  return '${_month(local.month)} ${local.day}, ${local.year} $time';
}

String formatDue(DateTime due, DateTime now) {
  final localDue = due.toLocal();
  final localNow = now.toLocal();
  final diff = localDue.difference(localNow);
  if (diff.isNegative) {
    final late = localNow.difference(localDue);
    if (late.inMinutes < 60) return '${late.inMinutes} min overdue';
    if (late.inHours < 24) return '${late.inHours} h overdue';
    return '${late.inDays} d overdue';
  }
  if (diff.inMinutes < 60) return 'Due in ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Due in ${diff.inHours} h';
  return formatWhen(due);
}

String _time(DateTime local) {
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final suffix = local.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

String _month(int month) {
  const names = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return names[month - 1];
}
