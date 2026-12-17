abstract final class DateFormatter {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${_months[local.month - 1]} ${local.year}, $hh:$mm';
  }

  static String formatShortDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    return '${local.day} ${_months[local.month - 1]} ${local.year}';
  }

  static String formatDateRange(DateTime start, DateTime endInclusive) {
    final s = start.toLocal();
    final e = endInclusive.toLocal();
    if (s.year == e.year && s.month == e.month && s.day == e.day) {
      return formatShortDate(s);
    }
    if (s.year == e.year) {
      return '${s.day} ${_months[s.month - 1]} – ${e.day} ${_months[e.month - 1]} ${e.year}';
    }
    return '${formatShortDate(s)} – ${formatShortDate(e)}';
  }
}
