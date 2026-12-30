/// Tanggal transaksi disimpan sebagai `yyyy-MM-dd` dan jam sebagai `HH:mm`
/// sesuai jam lokal pengguna, sehingga tidak bergeser karena zona waktu.
abstract final class Dates {
  static const months = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', //
    'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];
  static const days = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu', //
  ];

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

  static String hm(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

  static DateTime parse(String ymd) => DateTime.utc(
    int.parse(ymd.substring(0, 4)),
    int.parse(ymd.substring(5, 7)),
    int.parse(ymd.substring(8, 10)),
  );

  static bool isValidDate(String s) =>
      RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) && ymd(parse(s)) == s;

  static bool isValidTime(String s) =>
      RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(s);

  /// `yyyy-MM`
  static String monthKey(String ymd) => ymd.substring(0, 7);

  static String shiftMonth(String monthKey, int delta) {
    final d = DateTime.utc(
      int.parse(monthKey.substring(0, 4)),
      int.parse(monthKey.substring(5, 7)) + delta,
    );
    return '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}';
  }

  /// Senin pada minggu tersebut.
  static String weekStart(String date) {
    final d = parse(date);
    return ymd(d.subtract(Duration(days: d.weekday - 1)));
  }

  static String addDays(String date, int n) =>
      ymd(parse(date).add(Duration(days: n)));

  /// DD/MM/YYYY
  static String short(String date) =>
      '${date.substring(8, 10)}/'
      '${date.substring(5, 7)}/${date.substring(0, 4)}';

  static String long(String date) {
    final d = parse(date);
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  static String monthLabel(String monthKey) =>
      '${months[int.parse(monthKey.substring(5, 7)) - 1]} '
      '${monthKey.substring(0, 4)}';

  static String monthShort(String monthKey) =>
      months[int.parse(monthKey.substring(5, 7)) - 1].substring(0, 3);
}

/// Rentang tanggal inklusif; batas null berarti tanpa batas.
class DateRange {
  const DateRange([this.from, this.to]);

  factory DateRange.month(String monthKey) {
    final next = Dates.parse('${Dates.shiftMonth(monthKey, 1)}-01');
    return DateRange(
      '$monthKey-01',
      Dates.ymd(next.subtract(const Duration(days: 1))),
    );
  }

  final String? from;
  final String? to;

  bool contains(String date) =>
      (from == null || date.compareTo(from!) >= 0) &&
      (to == null || date.compareTo(to!) <= 0);
}
