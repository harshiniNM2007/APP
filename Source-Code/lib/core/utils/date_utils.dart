/// Lightweight date helpers that avoid external localization dependencies.
abstract final class AppDateUtils {
  static const List<String> _months = <String>[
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

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Signed number of calendar days from [reference] (default today) to [target].
  /// Uses UTC midnights so DST transitions never cause off-by-one expiry counts.
  static int daysUntil(DateTime target, {DateTime? reference}) {
    final DateTime ref = reference ?? DateTime.now();
    final DateTime utcRef = DateTime.utc(ref.year, ref.month, ref.day);
    final DateTime utcEnd = DateTime.utc(target.year, target.month, target.day);
    return utcEnd.difference(utcRef).inDays;
  }

  /// Formats a date like `14 Jan 2027`.
  static String formatShort(DateTime date) {
    final String month = _months[date.month - 1];
    return '${date.day} $month ${date.year}';
  }

  /// Human-friendly relative expiry description for cards and screen readers.
  static String formatExpiryCountdown(DateTime expiryDate, {DateTime? now}) {
    final int days = daysUntil(expiryDate, reference: now);
    if (days < 0) {
      final int overdue = days.abs();
      return overdue == 1 ? 'Expired 1 day ago' : 'Expired $overdue days ago';
    }
    if (days == 0) {
      return 'Expires today';
    }
    if (days == 1) {
      return 'Expires tomorrow';
    }
    if (days <= 60) {
      return 'Expires in $days days';
    }
    final int months = (days / 30).floor();
    return 'Expires in ~$months mo';
  }
}
