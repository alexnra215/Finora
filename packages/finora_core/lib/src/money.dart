/// Semua nilai uang disimpan sebagai bilangan bulat dalam satuan sen
/// (Rp1 = 100). Tidak ada aritmetika floating point pada saldo.
abstract final class Money {
  static const int scale = 100;

  /// 13 digit rupiah: aman di integer 64-bit walaupun dijumlahkan ribuan kali.
  static const int _maxMajorDigits = 13;

  static int fromRupiah(int rupiah) => rupiah * scale;

  static String format(int minor, {bool symbol = true}) {
    final sign = minor < 0 ? '-' : '';
    final abs = minor.abs();
    final major = group((abs ~/ scale).toString());
    final cents = abs % scale;
    final fraction = cents == 0 ? '' : ',${cents.toString().padLeft(2, '0')}';
    return '$sign${symbol ? 'Rp' : ''}$major$fraction';
  }

  /// Format ringkas untuk grafik: Rp450 rb, Rp1,8 jt.
  static String compact(int minor) {
    final sign = minor < 0 ? '-' : '';
    final rupiah = minor.abs() ~/ scale;
    String unit(int divisor, String suffix) {
      final tenths = rupiah * 10 ~/ divisor;
      final whole = tenths ~/ 10;
      final rest = tenths % 10;
      return '${sign}Rp${group('$whole')}${rest == 0 ? '' : ',$rest'} $suffix';
    }

    if (rupiah >= 1000000000) return unit(1000000000, 'M');
    if (rupiah >= 1000000) return unit(1000000, 'jt');
    if (rupiah >= 1000) return unit(1000, 'rb');
    return '${sign}Rp$rupiah';
  }

  /// Menerima format Indonesia: `3000000`, `3.000.000`, `Rp 1.234,50`.
  /// Mengembalikan null untuk masukan ambigu (mis. `1.5` atau `1,000,000`)
  /// dan untuk nilai negatif.
  static int? parse(String input) {
    var text = input.trim().replaceAll(' ', '');
    if (text.toLowerCase().startsWith('rp')) text = text.substring(2);
    if (text.startsWith('.')) return null;
    final match = RegExp(
      r'^(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?$',
    ).firstMatch(text);
    if (match == null) return null;
    final major = match.group(1)!.replaceAll('.', '');
    if (major.length > _maxMajorDigits) return null;
    final cents = (match.group(2) ?? '').padRight(2, '0');
    return int.parse(major) * scale + int.parse(cents);
  }

  /// Menambahkan pemisah ribuan pada deretan digit.
  static String group(String digits) {
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write('.');
      out.write(digits[i]);
    }
    return out.toString();
  }

  /// Merapikan teks yang sedang diketik di kolom nominal.
  static String formatTyping(String input) {
    final comma = input.indexOf(',');
    var major = (comma < 0 ? input : input.substring(0, comma))
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (major.length > _maxMajorDigits) {
      major = major.substring(0, _maxMajorDigits);
    }
    if (comma < 0) return group(major);
    var cents = input.substring(comma + 1).replaceAll(RegExp(r'\D'), '');
    if (cents.length > 2) cents = cents.substring(0, 2);
    return '${major.isEmpty ? '0' : group(major)},$cents';
  }

  /// Persentase bulat (dibulatkan ke terdekat); 0 bila pembagi nol.
  static int percent(int part, int whole) =>
      whole <= 0 ? 0 : (part * 100 + whole ~/ 2) ~/ whole;

  /// Membagi [total] menurut basis poin (10000 = 100%). Bila jumlah basis poin
  /// 10000, jumlah hasil selalu persis sama dengan [total].
  static List<int> allocate(int total, List<int> basisPoints) {
    final result = [for (final bp in basisPoints) total * bp ~/ 10000];
    final sumBp = basisPoints.fold(0, (a, b) => a + b);
    var rest = total * sumBp ~/ 10000 - result.fold(0, (a, b) => a + b);
    for (var i = 0; rest > 0 && i < result.length; i++, rest--) {
      result[i] += 1;
    }
    return result;
  }
}
