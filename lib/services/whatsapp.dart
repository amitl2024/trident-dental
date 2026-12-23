import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/catalog.dart';
import '../data/models.dart';

/// Standard package sends these automatically through the WhatsApp Business
/// provider (server job). Until that is connected, the same text opens in
/// WhatsApp so the desk can tap Send.
class WhatsApp {
  static String bookingText(Patient p, Appointment a, Branch b) =>
      'Namaskar ${p.name.split(' ').first} 🙏\n'
      'Your dental visit at $clinicName, ${b.name} is booked for '
      '${DateFormat('EEEE, d MMM').format(a.start)} at ${DateFormat('h:mm a').format(a.start)}.\n'
      'Token no. ${a.token}. Please come 10 minutes early.';

  static String reminderText(Patient p, Appointment a, Branch b) =>
      'Reminder: ${p.name.split(' ').first}, your dental visit is tomorrow '
      '${DateFormat('h:mm a').format(a.start)} at $clinicName, ${b.name}. '
      'Reply 1 to confirm, 2 to change.';

  static Future<bool> open(String phone, String text) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final full = digits.length == 10 ? '91$digits' : digits;
    final uri = Uri.parse('https://wa.me/$full?text=${Uri.encodeComponent(text)}');
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> call(String phone) => launchUrl(Uri.parse('tel:$phone'));
}
