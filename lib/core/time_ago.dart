const _months = [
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

const _monthsLong = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "5m ago", "3h ago", "Yesterday", "Nov 12" …
String timeAgo(DateTime date, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final d = n.difference(date);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays == 1) return 'Yesterday';
  if (d.inDays < 7) return '${d.inDays}d ago';
  final sameYear = date.year == n.year;
  return sameYear
      ? '${_months[date.month - 1]} ${date.day}'
      : '${_months[date.month - 1]} ${date.day}, ${date.year}';
}

/// "November 23, 2026"
String longDate(DateTime date) =>
    '${_monthsLong[date.month - 1]} ${date.day}, ${date.year}';
