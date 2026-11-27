/// Accepts 07XXXXXXXX, 7XXXXXXXX, +962… and 00962…; returns +9627XXXXXXXX,
/// or null if it is not a Jordanian mobile number. The server checks again.
String? normalizeJordanPhone(String input) {
  final digits = input
      // Arabic keyboards may type Arabic-Indic digits.
      .replaceAllMapped(
        RegExp('[٠-٩]'),
        (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
      )
      .replaceAll(RegExp(r'[\s()-]'), '');
  final match = RegExp(r'^(?:\+962|00962|962|0)?(7[789]\d{7})$')
      .firstMatch(digits);
  return match == null ? null : '+962${match[1]}';
}
