import 'money.dart';

/// The ready-made WhatsApp reminder from the business case.
String reminderMessage({
  required String debtorName,
  required String creditorName,
  required int amountSen,
  required String groupName,
  String duitNowId = '',
}) {
  final payLine = duitNowId.isEmpty
      ? 'You can pay $creditorName by DuitNow or transfer.'
      : 'You can pay by DuitNow to $duitNowId ($creditorName).';
  return 'Hi $debtorName! Friendly reminder from KongsiKita: '
      'you still owe $creditorName ${formatRM(amountSen)} for "$groupName". '
      '$payLine Thank you! 🙏';
}

/// Turns a Malaysian phone number like "012-345 6789" into "60123456789"
/// for wa.me links. Returns an empty string if there are no digits.
String waPhone(String phone) {
  var digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '';
  if (digits.startsWith('0')) digits = '6$digits';
  return digits;
}

/// WhatsApp link that opens a chat with the message typed in.
/// Without a phone number WhatsApp asks which chat to send it to.
Uri whatsAppUri(String phone, String message) {
  final p = waPhone(phone);
  return Uri.parse('https://wa.me/$p?text=${Uri.encodeComponent(message)}');
}
