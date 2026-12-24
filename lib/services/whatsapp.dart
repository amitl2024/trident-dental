import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/catalog.dart';
import '../data/lang.dart';
import '../data/models.dart';
import '../data/store.dart' show dayOf;

/// Opens WhatsApp with the message ready, so the desk only taps Send. Messages
/// follow the language chosen in the app. The Standard package will later send
/// the reminders by itself through the WhatsApp Business provider.
class WhatsApp {
  static String _first(Patient p) => p.name.split(' ').first;
  static String _day(DateTime d) => localDates(DateFormat('EEEE, d MMM').format(d));
  static String _time(DateTime d) => DateFormat('h:mm a').format(d);
  static String _money(int v) => '₹${NumberFormat('#,##,##0', 'en_IN').format(v)}';
  static String _at(Branch b) => '$clinicName, ${tr(b.name)}';

  static String bookingText(Patient p, Appointment a, Branch b) => switch (currentLang) {
        Lang.en => 'Namaskar ${_first(p)},\nYour dental visit at ${_at(b)} is booked for ${_day(a.start)} at ${_time(a.start)}.\n'
            'Token no. ${a.token}. Please come 10 minutes early.',
        Lang.mr => 'नमस्कार ${_first(p)},\n${_at(b)} येथे तुमची दातांची भेट ${_day(a.start)} रोजी ${_time(a.start)} वाजता ठरली आहे.\n'
            'टोकन क्र. ${a.token}. कृपया १० मिनिटे आधी या.',
        Lang.hi => 'नमस्कार ${_first(p)},\n${_at(b)} में आपकी दाँतों की अपॉइंटमेंट ${_day(a.start)} को ${_time(a.start)} बजे तय हुई है।\n'
            'टोकन नं. ${a.token}। कृपया 10 मिनट पहले आएँ।',
      };

  static String lateText(Patient p, Appointment a, Branch b) => switch (currentLang) {
        Lang.en => 'Namaskar ${_first(p)},\nYour dental visit at ${_at(b)} was at ${_time(a.start)} today. Are you on your way?\nIf you cannot come, please reply and we will give you another time.',
        Lang.mr => 'नमस्कार ${_first(p)},\n${_at(b)} येथे तुमची भेट आज ${_time(a.start)} वाजता होती. तुम्ही येत आहात का?\nयेणे शक्य नसेल तर कृपया कळवा, आम्ही दुसरी वेळ देऊ.',
        Lang.hi => 'नमस्कार ${_first(p)},\n${_at(b)} में आपकी अपॉइंटमेंट आज ${_time(a.start)} बजे थी। क्या आप आ रहे हैं?\nअगर नहीं आ सकते तो कृपया बताएँ, हम दूसरा समय देंगे।',
      };

  static String movedText(Patient p, Appointment a, Branch b) => switch (currentLang) {
        Lang.en => 'Namaskar ${_first(p)},\nYour dental visit at ${_at(b)} has a new time: ${_day(a.start)} at ${_time(a.start)}.\nToken no. ${a.token}. Please come 10 minutes early.',
        Lang.mr => 'नमस्कार ${_first(p)},\n${_at(b)} येथील तुमच्या भेटीची नवीन वेळ: ${_day(a.start)}, ${_time(a.start)}.\nटोकन क्र. ${a.token}. कृपया १० मिनिटे आधी या.',
        Lang.hi => 'नमस्कार ${_first(p)},\n${_at(b)} में आपकी अपॉइंटमेंट का नया समय: ${_day(a.start)}, ${_time(a.start)}।\nटोकन नं. ${a.token}। कृपया 10 मिनट पहले आएँ।',
      };

  static String reminderText(Patient p, Appointment a, Branch b) => switch (currentLang) {
        Lang.en => 'Namaskar ${_first(p)},\nA reminder of your dental visit on ${_day(a.start)} at ${_time(a.start)}, ${_at(b)}.\n'
            'If you cannot come, please reply and we will change the time.',
        Lang.mr => 'नमस्कार ${_first(p)},\n${_at(b)} येथील तुमच्या भेटीची आठवण: ${_day(a.start)}, ${_time(a.start)}.\n'
            'येणे शक्य नसेल तर कृपया कळवा, आपण वेळ बदलू.',
        Lang.hi => 'नमस्कार ${_first(p)},\n${_at(b)} में आपकी अपॉइंटमेंट की याद: ${_day(a.start)}, ${_time(a.start)}।\n'
            'अगर आप नहीं आ सकते तो कृपया बताएँ, हम समय बदल देंगे।',
      };

  static String missedText(Patient p, Appointment a, Branch b) => switch (currentLang) {
        Lang.en => 'Namaskar ${_first(p)},\nWe missed you on ${_day(a.start)} at ${_at(b)}.\nPlease reply with a day that suits you and we will book it.',
        Lang.mr => 'नमस्कार ${_first(p)},\n${_day(a.start)} रोजी ${_at(b)} येथे तुमची भेट होऊ शकली नाही.\nतुम्हाला सोयीचा दिवस कळवा, आम्ही वेळ ठरवू.',
        Lang.hi => 'नमस्कार ${_first(p)},\n${_day(a.start)} को ${_at(b)} में आप नहीं आ पाए।\nकृपया अपनी सुविधा का दिन बताएँ, हम समय तय कर देंगे।',
      };

  static String recallText(Patient p, Branch b) => switch (currentLang) {
        Lang.en => 'Namaskar ${_first(p)},\nIt has been over 6 months since your last dental visit at ${_at(b)}.\nPlease reply to book a check-up.',
        Lang.mr => 'नमस्कार ${_first(p)},\n${_at(b)} येथील तुमच्या मागील दंत तपासणीला ६ महिन्यांपेक्षा जास्त काळ झाला आहे.\nतपासणीसाठी वेळ ठरवण्यास कृपया कळवा.',
        Lang.hi => 'नमस्कार ${_first(p)},\n${_at(b)} में आपकी पिछली दाँतों की जाँच को 6 महीने से ज़्यादा हो गए हैं।\nजाँच का समय तय करने के लिए कृपया जवाब दें।',
      };

  static String dueText(Patient p, int due, Branch b) => switch (currentLang) {
        Lang.en => 'Namaskar ${_first(p)},\n${_money(due)} is still to be paid for your treatment at ${_at(b)}.\nYou can pay by cash, UPI or card at the clinic. Thank you.',
        Lang.mr => 'नमस्कार ${_first(p)},\n${_at(b)} येथील तुमच्या उपचाराचे ${_money(due)} देणे बाकी आहे.\nतुम्ही क्लिनिकमध्ये रोख, UPI किंवा कार्डने पैसे देऊ शकता. धन्यवाद.',
        Lang.hi => 'नमस्कार ${_first(p)},\n${_at(b)} में आपके इलाज के ${_money(due)} बाकी हैं।\nआप क्लिनिक में नकद, UPI या कार्ड से भुगतान कर सकते हैं। धन्यवाद।',
      };

  static String billText(Patient p, Bill bill, Branch b) => [
        '*$clinicName, ${tr(b.name)}*',
        '${tr('Bill no.')} ${bill.code}  ${localDates(DateFormat('d MMM yyyy').format(bill.date))}',
        p.name,
        '',
        for (final i in bill.items) '${tr(i.name)}: ${_money(i.amount)}',
        if (bill.discount > 0) '${tr('Discount')}: −${_money(bill.discount)}',
        '*${tr('Total')}: ${_money(bill.total)}*',
        '${tr('Paid')}: ${_money(bill.paid)}',
        if (bill.due > 0) '*${tr('Still to pay')}: ${_money(bill.due)}*',
      ].join('\n');

  /// The message that fits where a visit stands now.
  static String visitText(Patient p, Appointment a, Branch b) => switch (a.status) {
        ApptStatus.done || ApptStatus.inChair => helloText(p),
        ApptStatus.missed => missedText(p, a, b),
        // Booked, but the day has gone by.
        ApptStatus.booked when dayOf(a.start).isBefore(dayOf(DateTime.now())) => missedText(p, a, b),
        ApptStatus.booked when a.minutesLate(DateTime.now()) > 0 => lateText(p, a, b),
        _ => bookingText(p, a, b),
      };

  static String helloText(Patient p) => '${currentLang == Lang.en ? 'Namaskar' : 'नमस्कार'} ${_first(p)}, ';

  /// The number WhatsApp needs: country code first, no zeros or signs. Null if it cannot be a mobile number.
  static String? number(String phone) {
    final d = phone.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp('^0+'), '');
    if (d.length == 10) return '91$d';
    return d.length > 10 && d.length <= 15 ? d : null;
  }

  static Future<bool> open(String phone, String text) async {
    final to = number(phone);
    if (to == null) return false;
    try {
      return await launchUrl(Uri.parse('https://wa.me/$to?text=${Uri.encodeComponent(text)}'), mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> call(String phone) => launchUrl(Uri.parse('tel:$phone'));
}
