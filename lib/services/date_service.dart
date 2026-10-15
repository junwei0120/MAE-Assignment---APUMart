import 'package:cloud_firestore/cloud_firestore.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _two(int n) => n.toString().padLeft(2, '0');

/// Firestore Timestamp -> DateTime. Returns null while the server
/// timestamp is still pending (just-sent message).
DateTime? toDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  return null;
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

int _daysAgo(DateTime t) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  return today.difference(day).inDays;
}

/// 14:05
String formatTime(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

/// Date separator inside the chat room: Today / Yesterday / Mon / 5 Oct 2026
String formatDayLabel(DateTime t) {
  final diff = _daysAgo(t);
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return _weekdays[t.weekday - 1];
  return '${t.day} ${_months[t.month - 1]} ${t.year}';
}

/// Time shown on the chat list: 14:05 / Yesterday / Mon / 05/10/2026
String formatChatListTime(DateTime t) {
  final diff = _daysAgo(t);
  if (diff == 0) return formatTime(t);
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return _weekdays[t.weekday - 1];
  return '${_two(t.day)}/${_two(t.month)}/${t.year}';
}