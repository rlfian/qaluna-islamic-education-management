class MurajaahService {
  static const List<int> intervals = [3, 7, 14, 30];

  /// Computes the next Spaced Repetition interval (3 -> 7 -> 14 -> 30 days)
  /// based on consecutive successful murajaah count.
  static int nextIntervalDays(int consecutivePassCount, {required bool passed}) {
    if (!passed) return intervals.first; // Reset to 3 days if ULANG
    final idx = consecutivePassCount.clamp(0, intervals.length - 1);
    return intervals[idx];
  }

  static String computeNextDueDateIso(
    String referenceDateIso,
    int intervalDays,
  ) {
    final date = DateTime.parse(referenceDateIso.substring(0, 10));
    final next = date.add(Duration(days: intervalDays));
    return _formatDate(next);
  }

  static bool isMurajaahDue({
    required String statusHafalan,
    required String? jadwalMurajaahBerikutnya,
    DateTime? today,
  }) {
    if (statusHafalan != 'LULUS_TASMI' || jadwalMurajaahBerikutnya == null) {
      return false;
    }
    final now = today ?? DateTime.now();
    final todayStr = _formatDate(now);
    return jadwalMurajaahBerikutnya.compareTo(todayStr) <= 0;
  }

  static String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
