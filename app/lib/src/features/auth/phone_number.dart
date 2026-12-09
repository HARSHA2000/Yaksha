/// Indian mobile numbers: 10 digits starting with 6–9.
/// Accepts spaces/dashes and an optional +91 / 91 / 0 prefix.
/// Returns E.164 (+91XXXXXXXXXX) or null if invalid.
String? toIndianE164(String input) {
  var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length == 12 && digits.startsWith('91')) {
    digits = digits.substring(2);
  } else if (digits.length == 11 && digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(digits)) return null;
  return '+91$digits';
}

/// "+919999900001" -> "+91 99999 00001" for display.
String formatIndianE164(String e164) {
  if (!RegExp(r'^\+91[0-9]{10}$').hasMatch(e164)) return e164;
  final d = e164.substring(3);
  return '+91 ${d.substring(0, 5)} ${d.substring(5)}';
}
