class DateFormatter {
  static String formatRelative(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date).inDays;

    if (now.year == date.year && now.month == date.month && now.day == date.day) {
      return 'Today - ${_formatSimple(date)}';
    } else if (difference == 1 || (now.day - date.day == 1 && now.month == date.month && now.year == date.year)) {
      return 'Yesterday - ${_formatSimple(date)}';
    } else {
      return _formatSimple(date);
    }
  }

  static String _formatSimple(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]}';
  }
  
  static String formatDateTimeStr(DateTime date) {
    String min = date.minute.toString().padLeft(2, '0');
    return '${_formatSimple(date)}, ${date.hour}:$min';
  }
}
