/// The three languages of the app.
///
/// Screens are written in English. Every [Text] in the app (see widgets/ui.dart)
/// passes through [tr], which looks the English up here. Names, notes and
/// anything not listed are shown as they are. In a key, # stands for a number,
/// amount, date or time and @ for a branch name.
enum Lang { en, mr, hi }

Lang currentLang = Lang.en;

const langNames = {Lang.en: 'English', Lang.mr: 'मराठी', Lang.hi: 'हिंदी'};

final _cache = <Lang, Map<String, String>>{Lang.mr: {}, Lang.hi: {}};

String tr(String en) {
  if (currentLang == Lang.en || en.isEmpty) return en;
  final c = _cache[currentLang]!;
  if (c.length > 4000) c.clear();
  return c[en] ??= _find(en);
}

String? _exact(String s) {
  final w = _words[s];
  return w == null ? null : (currentLang == Lang.mr ? w.$1 : w.$2);
}

final _spaces = RegExp(r'^(\s*)(.*?)(\s*)$', dotAll: true);
final _dot = RegExp(r'\s+·\s+');
final _count = RegExp(r'^(.+) \((\d+)\)$');
final _latin = RegExp('[A-Za-z]');

String _find(String s) {
  if (!_latin.hasMatch(s)) return s;
  final m = _spaces.firstMatch(s)!;
  if (m[1]!.isNotEmpty || m[3]!.isNotEmpty) return '${m[1]}${_find(m[2]!)}${m[3]}';
  final whole = _exact(s) ?? _pattern(s);
  if (whole != null) return whole;
  if (s.contains('\n')) return s.split('\n').map(_find).join('\n');
  if (_dot.hasMatch(s)) return s.split(_dot).map(_find).join(' · ');
  final n = _count.firstMatch(s);
  if (n != null) return '${_find(n[1]!)} (${n[2]})';
  final colon = s.indexOf(': ');
  if (colon > 0) {
    final head = _exact(s.substring(0, colon));
    if (head != null) return '$head: ${_find(s.substring(colon + 2))}';
  }
  final parts = s.split(', ');
  if (parts.length > 1) {
    final t = [for (final p in parts) _exact(p)];
    if (!t.contains(null)) return t.join(', ');
  }
  return localDates(s);
}

const _branches = 'Sangli|Miraj|Kupwad';
const _mon = 'Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|June?|July?|Aug(?:ust)?|Sep(?:tember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?';
const _dayName = 'Mon(?:day)?|Tue(?:sday)?|Wed(?:nesday)?|Thu(?:rsday)?|Fri(?:day)?|Sat(?:urday)?|Sun(?:day)?';
final _slot = RegExp('\\b(?:$_branches)\\b|(?:\\b(?:$_dayName),? )?\\b\\d{1,2} (?:$_mon)\\b(?: \\d{4})?|\\b(?:$_mon) \\d{4}\\b|\\d{1,2}:\\d\\d(?: [AP]M)?|[−-]?₹?\\d[\\d,]*');
final _isBranch = RegExp('^(?:$_branches)\$');

String? _pattern(String s) {
  final nums = <String>[], names = <String>[];
  final key = s.replaceAllMapped(_slot, (m) {
    final v = m[0]!;
    if (_isBranch.hasMatch(v)) {
      names.add(_exact(v) ?? v);
      return '@';
    }
    nums.add(localDates(v));
    return '#';
  });
  if (nums.isEmpty && names.isEmpty) return null;
  final t = _exact(key);
  if (t == null) return null;
  var i = 0, j = 0;
  return t.replaceAllMapped(RegExp('[#@]'), (m) => m[0] == '#' ? nums[i++] : names[j++]);
}

final _dateWord = RegExp('\\b(?:$_mon|$_dayName)\\b');

/// '24 Dec' and 'Thursday' in the chosen language. Digits stay 1, 2, 3.
String localDates(String s) {
  if (currentLang == Lang.en) return s;
  if (!s.contains(RegExp(r'\d')) && !RegExp('^(?:$_mon|$_dayName)\$').hasMatch(s)) return s;
  return s.replaceAllMapped(_dateWord, (m) {
    final w = _dates[m[0]!];
    return w == null ? m[0]! : (currentLang == Lang.mr ? w.$1 : w.$2);
  });
}

const _dates = <String, (String, String)>{
  'Monday': ('सोमवार', 'सोमवार'), 'Tuesday': ('मंगळवार', 'मंगलवार'), 'Wednesday': ('बुधवार', 'बुधवार'), 'Thursday': ('गुरुवार', 'गुरुवार'),
  'Friday': ('शुक्रवार', 'शुक्रवार'), 'Saturday': ('शनिवार', 'शनिवार'), 'Sunday': ('रविवार', 'रविवार'),
  'Mon': ('सोम', 'सोम'), 'Tue': ('मंगळ', 'मंगल'), 'Wed': ('बुध', 'बुध'), 'Thu': ('गुरु', 'गुरु'), 'Fri': ('शुक्र', 'शुक्र'), 'Sat': ('शनि', 'शनि'), 'Sun': ('रवि', 'रवि'),
  'January': ('जानेवारी', 'जनवरी'), 'February': ('फेब्रुवारी', 'फ़रवरी'), 'March': ('मार्च', 'मार्च'), 'April': ('एप्रिल', 'अप्रैल'), 'May': ('मे', 'मई'),
  'June': ('जून', 'जून'), 'July': ('जुलै', 'जुलाई'), 'August': ('ऑगस्ट', 'अगस्त'), 'September': ('सप्टेंबर', 'सितंबर'), 'October': ('ऑक्टोबर', 'अक्टूबर'),
  'November': ('नोव्हेंबर', 'नवंबर'), 'December': ('डिसेंबर', 'दिसंबर'),
  'Jan': ('जाने', 'जन'), 'Feb': ('फेब्रु', 'फ़र'), 'Mar': ('मार्च', 'मार्च'), 'Apr': ('एप्रिल', 'अप्रैल'), 'Jun': ('जून', 'जून'), 'Jul': ('जुलै', 'जुला'),
  'Aug': ('ऑग', 'अग'), 'Sep': ('सप्टें', 'सितं'), 'Oct': ('ऑक्टो', 'अक्टू'), 'Nov': ('नोव्हें', 'नवं'), 'Dec': ('डिसें', 'दिसं'),
};

/// English: (Marathi, Hindi)
const _words = <String, (String, String)>{
  // Places
  'Sangli': ('सांगली', 'सांगली'),
  'Miraj': ('मिरज', 'मिरज'),
  'Kupwad': ('कुपवाड', 'कुपवाड'),
  'Vishrambag': ('विश्रामबाग', 'विश्रामबाग'),
  'Market Yard': ('मार्केट यार्ड', 'मार्केट यार्ड'),
  'MIDC Road': ('एमआयडीसी रोड', 'एमआईडीसी रोड'),
  '@ branch': ('@ शाखा', '@ शाखा'),
  '@ front desk': ('@ स्वागत कक्ष', '@ रिसेप्शन'),
  '@ reception': ('@ स्वागत कक्ष', '@ रिसेप्शन'),
  // Menu and frame
  'Today': ('आज', 'आज'),
  'Patients': ('रुग्ण', 'मरीज़'),
  'Calendar': ('कॅलेंडर', 'कैलेंडर'),
  'Money': ('हिशोब', 'हिसाब'),
  'Billing': ('बिल', 'बिल'),
  'Reports': ('अहवाल', 'रिपोर्ट'),
  'Clinic': ('क्लिनिक', 'क्लिनिक'),
  'Finance': ('पैसे', 'पैसे'),
  'Change': ('बदला', 'बदलें'),
  'Change branch': ('शाखा बदला', 'शाखा बदलें'),
  'Choose branch': ('शाखा निवडा', 'शाखा चुनें'),
  'All branches': ('सर्व शाखा', 'सभी शाखाएँ'),
  'Doctor': ('डॉक्टर', 'डॉक्टर'),
  'Admin': ('मुख्य', 'मुख्य'),
  'admin': ('मुख्य', 'मुख्य'),
  'Doctor (Admin)': ('डॉक्टर', 'डॉक्टर'),
  'Front desk': ('स्वागत कक्ष', 'रिसेप्शन'),
  'Language': ('भाषा', 'भाषा'),
  'Log out': ('बाहेर पडा', 'लॉग आउट'),
  'You will need your PIN to sign in again': ('पुन्हा आत येण्यासाठी तुमचा पिन लागेल', 'फिर से अंदर आने के लिए आपका पिन लगेगा'),
  'Cancel': ('रद्द करा', 'रद्द करें'),
  'Back': ('मागे', 'पीछे'),
  'Next': ('पुढे', 'आगे'),
  'Go back': ('मागे जा', 'वापस जाएँ'),
  // Sign in
  'Sign in': ('आत या', 'अंदर आएँ'),
  'Choose your desk and enter 4-digit PIN': ('तुमची जागा निवडा आणि ४ अंकी पिन टाका', 'अपनी जगह चुनें और 4 अंकों का पिन डालें'),
  'Who is signing in?': ('कोण आत येत आहे?', 'कौन अंदर आ रहा है?'),
  'Enter PIN': ('पिन टाका', 'पिन डालें'),
  'Wrong PIN, try again': ('पिन चुकीचा आहे, पुन्हा टाका', 'पिन गलत है, फिर से डालें'),
  'Clear': ('पुसा', 'मिटाएँ'),
  'Demo PINs: doctor 1111, Sangli 2222, Miraj 3333, Kupwad 4444': ('डेमो पिन: डॉक्टर 1111, सांगली 2222, मिरज 3333, कुपवाड 4444', 'डेमो पिन: डॉक्टर 1111, सांगली 2222, मिरज 3333, कुपवाड 4444'),
  'Three branches,\none patient record': ('तीन शाखा,\nएकच रुग्ण नोंद', 'तीन शाखाएँ,\nमरीज़ का एक ही रिकॉर्ड'),
  'Visits, X-rays, prescriptions and bills for the doctor and every front desk': ('डॉक्टर आणि प्रत्येक शाखेसाठी भेटी, एक्स-रे, औषधे आणि बिले', 'डॉक्टर और हर शाखा के लिए विज़िट, एक्स-रे, दवाइयाँ और बिल'),
  'Which branch are you at?': ('तुम्ही कोणत्या शाखेत आहात?', 'आप किस शाखा में हैं?'),
  'You will see only the patients of this branch': ('तुम्हाला फक्त या शाखेचे रुग्ण दिसतील', 'आपको सिर्फ़ इस शाखा के मरीज़ दिखेंगे'),
  'No one waiting': ('कोणी थांबलेले नाही', 'कोई इंतज़ार में नहीं'),
  '# waiting': ('# थांबले आहेत', '# इंतज़ार में'),
  // Today
  'With you now': ('आता तुमच्यासमोर', 'अभी आपके पास'),
  'Type the health problem': ('आजार लिहा', 'बीमारी लिखें'),
  'For example: Epilepsy, Kidney problem': ('उदा. फिट येणे, किडनीचा त्रास', 'जैसे मिर्गी, किडनी की समस्या'),
  'Check the mobile number': ('मोबाइल नंबर तपासा', 'मोबाइल नंबर जाँचें'),
  'WhatsApp did not open': ('WhatsApp उघडले नाही', 'WhatsApp नहीं खुला'),
  '# min late': ('# मिनिटे उशीर', '# मिनट देर'),
  '# hour late': ('# तास उशीर', '# घंटा देर'),
  '# hours late': ('# तास उशीर', '# घंटे देर'),
  'Reschedule': ('वेळ बदला', 'समय बदलें'),
  'Reschedule visit': ('भेटीची वेळ बदला', 'विज़िट का समय बदलें'),
  'Visit moved': ('भेटीची वेळ बदलली', 'विज़िट का समय बदल गया'),
  'Move to #, #': ('#, # ला बदला', '#, # पर बदलें'),
  'With the doctor': ('डॉक्टरांकडे', 'डॉक्टर के पास'),
  'Drop here': ('इथे सोडा', 'यहाँ छोड़ें'),
  'Hold a card and drag it to move the patient': ('रुग्ण हलवण्यासाठी कार्ड दाबून धरा आणि ओढा', 'मरीज़ को बदलने के लिए कार्ड दबाकर खींचें'),
  'With the doctor now': ('आता डॉक्टरांकडे', 'अभी डॉक्टर के पास'),
  'Next patient': ('पुढील रुग्ण', 'अगला मरीज़'),
  'No more patients today': ('आज आणखी रुग्ण नाहीत', 'आज और मरीज़ नहीं हैं'),
  'No one is waiting. The next visit is at #.': ('कोणी थांबलेले नाही. पुढील भेट # वाजता आहे.', 'कोई इंतज़ार में नहीं है। अगली विज़िट # बजे है।'),
  'No one is waiting': ('कोणी थांबलेले नाही', 'कोई इंतज़ार में नहीं है'),
  'Waiting': ('थांबले आहेत', 'इंतज़ार में'),
  'Coming later': ('नंतर येणार', 'बाद में आएँगे'),
  'Later': ('नंतर', 'बाद में'),
  'Done': ('झाले', 'हो गया'),
  'Open record': ('नोंद उघडा', 'रिकॉर्ड खोलें'),
  'Call in': ('आत बोलवा', 'अंदर बुलाएँ'),
  'Send in': ('आत पाठवा', 'अंदर भेजें'),
  'Arrived': ('आले', 'आ गए'),
  'Make bill': ('बिल बनवा', 'बिल बनाएँ'),
  'Make a bill': ('बिल बनवा', 'बिल बनाएँ'),
  'Billed': ('बिल झाले', 'बिल बन गया'),
  'Token': ('टोकन', 'टोकन'),
  'Token #': ('टोकन #', 'टोकन #'),
  'token #': ('टोकन #', 'टोकन #'),
  '# years': ('# वर्षे', '# साल'),
  '# yrs': ('# वर्षे', '# साल'),
  'Find patient': ('रुग्ण शोधा', 'मरीज़ खोजें'),
  'New patient': ('नवीन रुग्ण', 'नया मरीज़'),
  'Book visit': ('भेट ठरवा', 'विज़िट बुक करें'),
  'New bill': ('नवीन बिल', 'नया बिल'),
  'Collected today': ('आज जमा', 'आज जमा'),
  '# still to collect': ('# येणे बाकी', '# लेना बाकी'),
  '# visits': ('# भेटी', '# विज़िट'),
  'At clinic': ('क्लिनिकमध्ये', 'क्लिनिक में'),
  'Scheduled': ('ठरलेल्या', 'तय'),
  'Ready for bill': ('बिलासाठी तयार', 'बिल के लिए तैयार'),
  'Name, mobile or token': ('नाव, मोबाईल किंवा टोकन', 'नाम, मोबाइल या टोकन'),
  'Today so far': ('आजचा दिवस', 'आज अब तक'),
  'Finished': ('पूर्ण', 'पूरे हुए'),
  'Bills made': ('बनवलेली बिले', 'बने बिल'),
  'No one here': ('येथे कोणी नाही', 'यहाँ कोई नहीं'),
  'Call': ('फोन करा', 'फ़ोन करें'),
  'WhatsApp': ('WhatsApp', 'WhatsApp'),
  // Reminders
  'Reminders': ('आठवणी', 'याद दिलाएँ'),
  'Messages to send': ('पाठवायचे संदेश', 'भेजने वाले संदेश'),
  'All messages sent': ('सर्व संदेश पाठवले', 'सभी संदेश भेज दिए'),
  '# tomorrow': ('उद्या #', 'कल #'),
  '# on Monday': ('सोमवारी #', 'सोमवार को #'),
  '# missed': ('# आले नाहीत', '# नहीं आए'),
  '# overdue': ('# बरेच दिवस आले नाहीत', '# लंबे समय से नहीं आए'),
  'Tomorrow': ('उद्या', 'कल'),
  'Monday': ('सोमवार', 'सोमवार'),
  'Overdue': ('बरेच दिवस झाले', 'बहुत दिन हुए'),
  'Visits on #': ('# च्या भेटी', '# की विज़िट'),
  'Tap WhatsApp to open the message, then press Send': ('WhatsApp दाबा, संदेश उघडेल, मग Send दाबा', 'WhatsApp दबाएँ, संदेश खुलेगा, फिर Send दबाएँ'),
  'Booked but did not come': ('वेळ ठरली होती पण आले नाहीत', 'समय तय था पर नहीं आए'),
  'Not seen for 6 months or more': ('६ महिने किंवा जास्त काळ आले नाहीत', '6 महीने या ज़्यादा से नहीं आए'),
  'Missed #': ('# ला आले नाहीत', '# को नहीं आए'),
  'Last visit #': ('मागील भेट #', 'पिछली विज़िट #'),
  'Sent': ('पाठवले', 'भेज दिया'),
  'Send': ('पाठवा', 'भेजें'),
  'No visits to remind about': ('आठवण देण्यासाठी भेटी नाहीत', 'याद दिलाने के लिए कोई विज़िट नहीं'),
  'No one missed a visit': ('सर्वजण भेटीला आले', 'कोई विज़िट नहीं छूटी'),
  'No one is overdue': ('असे कोणी नाही', 'ऐसा कोई नहीं है'),
  'Book again': ('पुन्हा भेट ठरवा', 'फिर से बुक करें'),
  // Patients
  '# at @': ('@ येथे #', '@ में #'),
  'All': ('सर्व', 'सभी'),
  'New': ('नवीन', 'नए'),
  'Alerts': ('आजार', 'बीमारी'),
  'Everyone': ('सर्वजण', 'सभी'),
  'New this week': ('या आठवड्यातील नवीन', 'इस हफ़्ते के नए'),
  'Health alert': ('आजार असलेले', 'बीमारी वाले'),
  'Has next visit': ('पुढील भेट ठरली', 'अगली विज़िट तय'),
  'Name or mobile number': ('नाव किंवा मोबाईल नंबर', 'नाम या मोबाइल नंबर'),
  'Name or mobile': ('नाव किंवा मोबाईल', 'नाम या मोबाइल'),
  'No patient found.\nCheck the spelling or add a new patient.': ('रुग्ण सापडला नाही.\nनाव तपासा किंवा नवीन रुग्ण जोडा.', 'मरीज़ नहीं मिला।\nनाम जाँचें या नया मरीज़ जोड़ें।'),
  'No patient found': ('रुग्ण सापडला नाही', 'मरीज़ नहीं मिला'),
  'Add as new patient': ('नवीन रुग्ण म्हणून जोडा', 'नए मरीज़ के रूप में जोड़ें'),
  'Last visit': ('मागील भेट', 'पिछली विज़िट'),
  'Next visit': ('पुढील भेट', 'अगली विज़िट'),
  'next visit #, #': ('पुढील भेट #, #', 'अगली विज़िट #, #'),
  'next visit #': ('पुढील भेट #', 'अगली विज़िट #'),
  'First time': ('पहिल्यांदा', 'पहली बार'),
  // New patient
  'Who is the patient?': ('रुग्ण कोण आहे?', 'मरीज़ कौन है?'),
  'Full name': ('पूर्ण नाव', 'पूरा नाम'),
  'e.g. Sunita Jadhav': ('उदा. सुनीता जाधव', 'जैसे सुनीता जाधव'),
  'Mobile (WhatsApp)': ('मोबाईल (WhatsApp)', 'मोबाइल (WhatsApp)'),
  '10 digits': ('१० अंक', '10 अंक'),
  'Age': ('वय', 'उम्र'),
  'Years': ('वर्षे', 'साल'),
  'Gender': ('लिंग', 'लिंग'),
  'Male': ('पुरुष', 'पुरुष'),
  'Female': ('स्त्री', 'महिला'),
  'Area / address': ('भाग / पत्ता', 'इलाका / पता'),
  'Optional': ('ऐच्छिक', 'ज़रूरी नहीं'),
  'Any health problem?': ('काही आजार आहे का?', 'कोई बीमारी है?'),
  'Tap all that apply. The doctor will see this in red.': ('जे लागू असेल ते दाबा. डॉक्टरांना हे लाल रंगात दिसेल.', 'जो लागू हो उसे दबाएँ। डॉक्टर को यह लाल रंग में दिखेगा।'),
  'Diabetes': ('मधुमेह', 'शुगर'),
  'BP': ('बीपी', 'बीपी'),
  'Heart': ('हृदयविकार', 'दिल की बीमारी'),
  'Allergy': ('अ‍ॅलर्जी', 'एलर्जी'),
  'Pregnant': ('गरोदर', 'गर्भवती'),
  'Blood thinner': ('रक्त पातळ करणारे औषध', 'खून पतला करने की दवा'),
  'Asthma': ('दमा', 'दमा'),
  'Thyroid': ('थायरॉईड', 'थायरॉइड'),
  'Insurance card': ('विमा कार्ड', 'बीमा कार्ड'),
  'ID proof': ('ओळखपत्र', 'पहचान पत्र'),
  'Old report / X-ray': ('जुना रिपोर्ट / एक्स-रे', 'पुरानी रिपोर्ट / एक्स-रे'),
  'Upload papers': ('कागदपत्रे जोडा', 'काग़ज़ जोड़ें'),
  'Take a photo or choose a file. You can skip this.': ('फोटो काढा किंवा फाईल निवडा. हे नंतरही करू शकता.', 'फ़ोटो लें या फ़ाइल चुनें। इसे छोड़ भी सकते हैं।'),
  'Add more': ('आणखी जोडा', 'और जोड़ें'),
  'Tap to add': ('जोडण्यासाठी दाबा', 'जोड़ने के लिए दबाएँ'),
  'Added': ('जोडले', 'जोड़ा गया'),
  'Consent': ('संमती', 'सहमति'),
  'Read this to the patient, then give them the screen to sign.': ('हे रुग्णाला वाचून दाखवा, मग सही करण्यासाठी स्क्रीन द्या.', 'यह मरीज़ को पढ़कर सुनाएँ, फिर दस्तख़त के लिए स्क्रीन दें।'),
  'Treatment consent': ('उपचाराची संमती', 'इलाज की सहमति'),
  'Patient': ('रुग्ण', 'मरीज़'),
  'Patient signature': ('रुग्णाची सही', 'मरीज़ के दस्तख़त'),
  'Sign here with finger': ('येथे बोटाने सही करा', 'यहाँ उँगली से दस्तख़त करें'),
  'Next: papers': ('पुढे: कागदपत्रे', 'आगे: काग़ज़'),
  'Skip, go to consent': ('सोडा, संमतीकडे जा', 'छोड़ें, सहमति पर जाएँ'),
  'Next: consent': ('पुढे: संमती', 'आगे: सहमति'),
  'Save patient': ('रुग्ण जतन करा', 'मरीज़ सेव करें'),
  'Saved': ('जतन झाले', 'सेव हो गया'),
  'Patient no.': ('रुग्ण क्र.', 'मरीज़ नं.'),
  'consent signed': ('संमती सही झाली', 'सहमति पर दस्तख़त हुए'),
  'Send to waiting now': ('आता रांगेत पाठवा', 'अभी इंतज़ार में भेजें'),
  'Book a visit for later': ('नंतरची भेट ठरवा', 'बाद की विज़िट बुक करें'),
  'Open patient record': ('रुग्णाची नोंद उघडा', 'मरीज़ का रिकॉर्ड खोलें'),
  'All done': ('सर्व झाले', 'सब हो गया'),
  'Details': ('माहिती', 'जानकारी'),
  'Papers': ('कागदपत्रे', 'काग़ज़'),
  // Patient record
  'History': ('इतिहास', 'इतिहास'),
  'X-rays': ('एक्स-रे', 'एक्स-रे'),
  'Bills': ('बिले', 'बिल'),
  'Write visit note': ('भेटीची नोंद लिहा', 'विज़िट नोट लिखें'),
  'Case paper': ('केस पेपर', 'केस पेपर'),
  'Print case paper': ('केस पेपर छापा', 'केस पेपर प्रिंट करें'),
  'Mobile': ('मोबाईल', 'मोबाइल'),
  'Health': ('आजार', 'बीमारी'),
  'Nothing told': ('काही सांगितले नाही', 'कुछ नहीं बताया'),
  'Visits': ('भेटी', 'विज़िट'),
  'since #': ('# पासून', '# से'),
  'Not booked': ('ठरली नाही', 'तय नहीं'),
  'WhatsApp reminder set': ('WhatsApp आठवण ठेवली आहे', 'WhatsApp याद लगी है'),
  'No visits yet.\nThe doctor\'s notes will appear here.': ('अजून भेट झाली नाही.\nडॉक्टरांच्या नोंदी येथे दिसतील.', 'अभी कोई विज़िट नहीं।\nडॉक्टर के नोट यहाँ दिखेंगे।'),
  'Tooth #': ('दात #', 'दाँत #'),
  'Tooth #, #': ('दात #, #', 'दाँत #, #'),
  'Print': ('छापा', 'प्रिंट करें'),
  '#d': ('# दिवस', '# दिन'),
  'X-ray added to today\'s visit': ('एक्स-रे आजच्या भेटीत जोडला', 'एक्स-रे आज की विज़िट में जोड़ा गया'),
  'No X-rays yet': ('अजून एक्स-रे नाहीत', 'अभी कोई एक्स-रे नहीं'),
  'X-ray #': ('एक्स-रे #', 'एक्स-रे #'),
  'Signed on paper': ('कागदावर सही', 'काग़ज़ पर दस्तख़त'),
  'Consent signed': ('संमती सही झाली', 'सहमति पर दस्तख़त हुए'),
  'No papers uploaded': ('कागदपत्रे जोडलेली नाहीत', 'कोई काग़ज़ नहीं जोड़ा'),
  'Upload paper': ('कागद जोडा', 'काग़ज़ जोड़ें'),
  'Paper': ('कागद', 'काग़ज़'),
  'No bills yet': ('अजून बिल नाही', 'अभी कोई बिल नहीं'),
  // Visit note
  'Visit note': ('भेटीची नोंद', 'विज़िट नोट'),
  'Careful': ('काळजी घ्या', 'ध्यान दें'),
  'What was done?': ('काय उपचार केला?', 'क्या इलाज किया?'),
  'Notes': ('नोंदी', 'नोट'),
  'Listening, speak now': ('ऐकत आहे, आता बोला', 'सुन रहा है, अब बोलें'),
  'Tap the mic and speak': ('माईक दाबा आणि बोला', 'माइक दबाएँ और बोलें'),
  'Your spoken words appear here. You can also type or fix them.': ('तुम्ही बोललेले शब्द येथे दिसतील. तुम्ही लिहू किंवा दुरुस्तही करू शकता.', 'आपके बोले शब्द यहाँ दिखेंगे। आप लिख या ठीक भी कर सकते हैं।'),
  'Voice works on phone, tablet and Chrome. Please allow the microphone.': ('आवाज फोन, टॅबलेट आणि Chrome वर चालतो. कृपया माईकला परवानगी द्या.', 'आवाज़ फ़ोन, टैबलेट और Chrome पर चलती है। कृपया माइक की अनुमति दें।'),
  'Medicines': ('औषधे', 'दवाइयाँ'),
  'Advice (optional)': ('सल्ला (ऐच्छिक)', 'सलाह (ज़रूरी नहीं)'),
  'Warm salt water rinse': ('कोमट मिठाच्या पाण्याने गुळण्या', 'गुनगुने नमक पानी से कुल्ला'),
  'Soft food for 1 day': ('१ दिवस मऊ अन्न', '1 दिन नरम खाना'),
  'No hot drinks today': ('आज गरम पेय नको', 'आज गरम पेय नहीं'),
  'Brush twice daily': ('दिवसातून दोनदा ब्रश', 'दिन में दो बार ब्रश'),
  'After food': ('जेवणानंतर', 'खाने के बाद'),
  'Before food': ('जेवणापूर्वी', 'खाने से पहले'),
  'Rinse': ('गुळण्या', 'कुल्ला'),
  'When pain': ('दुखल्यास', 'दर्द होने पर'),
  'Not needed': ('गरज नाही', 'ज़रूरत नहीं'),
  '# days': ('# दिवस', '# दिन'),
  '# week': ('# आठवडा', '# हफ़्ता'),
  '# weeks': ('# आठवडे', '# हफ़्ते'),
  '# month': ('# महिना', '# महीना'),
  'Pick date': ('तारीख निवडा', 'तारीख चुनें'),
  'Remind on WhatsApp the day before': ('आदल्या दिवशी WhatsApp आठवण', 'एक दिन पहले WhatsApp पर याद दिलाएँ'),
  'Save': ('जतन करा', 'सेव करें'),
  'Save + print': ('जतन + छापा', 'सेव + प्रिंट'),
  'Save and print Rx': ('जतन करा आणि छापा', 'सेव करें और प्रिंट करें'),
  'Visit saved': ('भेट जतन झाली', 'विज़िट सेव हो गई'),
  'No picture copied. Copy the X-ray first, then paste.': ('फोटो कॉपी केलेला नाही. आधी एक्स-रे कॉपी करा, मग पेस्ट करा.', 'कोई फ़ोटो कॉपी नहीं है। पहले एक्स-रे कॉपी करें, फिर पेस्ट करें।'),
  'Press Ctrl + V to paste': ('पेस्ट करण्यासाठी Ctrl + V दाबा', 'पेस्ट करने के लिए Ctrl + V दबाएँ'),
  'Add X-ray photo': ('एक्स-रे फोटो जोडा', 'एक्स-रे फ़ोटो जोड़ें'),
  'Paste a copied picture or choose a photo': ('कॉपी केलेला फोटो पेस्ट करा किंवा निवडा', 'कॉपी किया फ़ोटो पेस्ट करें या चुनें'),
  'Copy in your X-ray software, click here, press Ctrl + V': ('एक्स-रे सॉफ्टवेअरमध्ये कॉपी करा, येथे क्लिक करा, Ctrl + V दाबा', 'एक्स-रे सॉफ़्टवेयर में कॉपी करें, यहाँ क्लिक करें, Ctrl + V दबाएँ'),
  'Paste': ('पेस्ट करा', 'पेस्ट करें'),
  'Photo / file': ('फोटो / फाईल', 'फ़ोटो / फ़ाइल'),
  'Choose file': ('फाईल निवडा', 'फ़ाइल चुनें'),
  'Pinch or scroll to zoom': ('मोठे करण्यासाठी बोटांनी ताणा', 'बड़ा करने के लिए उँगलियों से खींचें'),
  // Treatments and reasons
  'Consultation': ('सल्ला', 'परामर्श'),
  'Cleaning': ('दात साफ करणे', 'दाँतों की सफ़ाई'),
  'Scaling': ('दात साफ करणे', 'दाँतों की सफ़ाई'),
  'Filling': ('दात भरणे', 'दाँत भरना'),
  'Root canal': ('रूट कॅनाल', 'रूट कैनाल'),
  'Extraction': ('दात काढणे', 'दाँत निकालना'),
  'Crown / cap': ('कॅप', 'कैप'),
  'Crown fitting': ('कॅप बसवणे', 'कैप लगाना'),
  'X-ray': ('एक्स-रे', 'एक्स-रे'),
  'Braces': ('ब्रेसेस', 'ब्रेसेस'),
  'Braces check': ('ब्रेसेस तपासणी', 'ब्रेसेस जाँच'),
  'Denture': ('कवळी', 'नकली दाँत'),
  'Whitening': ('दात पांढरे करणे', 'दाँत सफ़ेद करना'),
  'Check-up': ('तपासणी', 'जाँच'),
  'Tooth pain': ('दातदुखी', 'दाँत दर्द'),
  'Follow-up': ('पुन्हा तपासणी', 'दोबारा जाँच'),
  // Calendar and booking
  'Day': ('दिवस', 'दिन'),
  'Week': ('आठवडा', 'हफ़्ता'),
  'Month': ('महिना', 'महीना'),
  'off': ('सुट्टी', 'छुट्टी'),
  'Now': ('आता', 'अभी'),
  'Back to today': ('आजवर परत या', 'आज पर लौटें'),
  'No visits on this day': ('या दिवशी भेटी नाहीत', 'इस दिन कोई विज़िट नहीं'),
  'Booked': ('ठरले', 'बुक'),
  'In chair': ('खुर्चीवर', 'कुर्सी पर'),
  'Missed': ('आले नाहीत', 'नहीं आए'),
  'Waiting at clinic': ('क्लिनिकमध्ये थांबले आहेत', 'क्लिनिक में इंतज़ार'),
  'In the chair': ('खुर्चीवर', 'कुर्सी पर'),
  'Did not come': ('आले नाहीत', 'नहीं आए'),
  'When': ('कधी', 'कब'),
  'Reason': ('कारण', 'कारण'),
  'Status': ('स्थिती', 'स्थिति'),
  'Reminder not sent yet': ('आठवण अजून पाठवली नाही', 'याद अभी नहीं भेजी'),
  'Reminder sent': ('आठवण पाठवली', 'याद भेज दी'),
  'No reminder': ('आठवण नाही', 'याद नहीं'),
  'Open patient': ('रुग्ण उघडा', 'मरीज़ खोलें'),
  'Send WhatsApp message': ('WhatsApp संदेश पाठवा', 'WhatsApp संदेश भेजें'),
  'Patient arrived': ('रुग्ण आले', 'मरीज़ आ गए'),
  'Cancel visit': ('भेट रद्द करा', 'विज़िट रद्द करें'),
  'Visit cancelled': ('भेट रद्द झाली', 'विज़िट रद्द हो गई'),
  'Book a visit': ('भेट ठरवा', 'विज़िट बुक करें'),
  'Choose patient': ('रुग्ण निवडा', 'मरीज़ चुनें'),
  'Choose patient first': ('आधी रुग्ण निवडा', 'पहले मरीज़ चुनें'),
  'Choose a time': ('वेळ निवडा', 'समय चुनें'),
  'Tmrw': ('उद्या', 'कल'),
  'Time': ('वेळ', 'समय'),
  'Taken': ('भरले', 'भरा'),
  'Book #, #': ('# रोजी # ला ठरवा', '# को # पर बुक करें'),
  'Visit booked': ('भेट ठरली', 'विज़िट बुक हो गई'),
  'Send on WhatsApp': ('WhatsApp वर पाठवा', 'WhatsApp पर भेजें'),
  // Money
  'Overview': ('एकूण', 'कुल'),
  'Expenses': ('खर्च', 'खर्च'),
  'Only you can see this page': ('हे पान फक्त तुम्हाला दिसते', 'यह पेज सिर्फ़ आपको दिखता है'),
  'Add expense': ('खर्च जोडा', 'खर्च जोड़ें'),
  'This month net': ('या महिन्याची शिल्लक', 'इस महीने की बचत'),
  'Collected': ('जमा', 'जमा'),
  'Patients still owe': ('रुग्णांकडून येणे', 'मरीज़ों से लेना बाकी'),
  '# patients': ('# रुग्ण', '# मरीज़'),
  '# patient': ('# रुग्ण', '# मरीज़'),
  'Tap to see who': ('कोण ते पाहण्यासाठी दाबा', 'कौन, देखने के लिए दबाएँ'),
  'Branch by branch': ('शाखेनुसार', 'शाखा के अनुसार'),
  'In  #': ('जमा  #', 'जमा  #'),
  'Out  #': ('खर्च  #', 'खर्च  #'),
  'All bills': ('सर्व बिले', 'सभी बिल'),
  'Not fully paid': ('पूर्ण पैसे बाकी', 'पूरा भुगतान नहीं'),
  'No bills': ('बिले नाहीत', 'कोई बिल नहीं'),
  'Cash': ('रोख', 'नकद'),
  'UPI': ('UPI', 'UPI'),
  'Card': ('कार्ड', 'कार्ड'),
  'Due #': ('बाकी #', 'बाकी #'),
  'Paid': ('दिले', 'भुगतान'),
  'Take payment': ('पैसे घ्या', 'पैसे लें'),
  'Still to pay': ('देणे बाकी', 'देना बाकी'),
  'Received #': ('# मिळाले', '# मिले'),
  'Payment saved': ('पैसे जतन झाले', 'भुगतान सेव हुआ'),
  'Bills made today at @': ('आज @ येथे बनवलेली बिले', 'आज @ में बने बिल'),
  'No bills made today': ('आज बिल बनवले नाही', 'आज कोई बिल नहीं बना'),
  'Other item': ('इतर', 'अन्य'),
  'What': ('काय', 'क्या'),
  'e.g. Medicine': ('उदा. औषध', 'जैसे दवा'),
  'Amount ₹': ('रक्कम ₹', 'रक़म ₹'),
  '₹ amount': ('₹ रक्कम', '₹ रक़म'),
  'Add': ('जोडा', 'जोड़ें'),
  'What was done? Tap to add': ('काय केले? जोडण्यासाठी दाबा', 'क्या किया? जोड़ने के लिए दबाएँ'),
  'Other': ('इतर', 'अन्य'),
  'Nothing added yet': ('अजून काही जोडले नाही', 'अभी कुछ नहीं जोड़ा'),
  'Discount': ('सूट', 'छूट'),
  'Total': ('एकूण', 'कुल'),
  'Paid now': ('आता दिलेले पैसे', 'अभी दिए पैसे'),
  'Full amount': ('पूर्ण रक्कम', 'पूरी रक़म'),
  'Part': ('काही भाग', 'कुछ हिस्सा'),
  'Add what was done': ('काय केले ते जोडा', 'क्या किया वह जोड़ें'),
  'Save bill': ('बिल जतन करा', 'बिल सेव करें'),
  '# paid': ('# दिले', '# दिए'),
  'Bill saved': ('बिल जतन झाले', 'बिल सेव हो गया'),
  'Bill': ('बिल', 'बिल'),
  'Bill no.': ('बिल क्र.', 'बिल नं.'),
  'Payments': ('मिळालेले पैसे', 'मिले पैसे'),
  'Print bill': ('बिल छापा', 'बिल प्रिंट करें'),
  'Amount received': ('मिळालेली रक्कम', 'मिली रक़म'),
  'Full #': ('पूर्ण #', 'पूरे #'),
  'Spent this month': ('या महिन्याचा खर्च', 'इस महीने का खर्च'),
  'No expenses this month': ('या महिन्यात खर्च नाही', 'इस महीने कोई खर्च नहीं'),
  'Rent': ('भाडे', 'किराया'),
  'Salary': ('पगार', 'वेतन'),
  'Material': ('साहित्य', 'सामान'),
  'Lab': ('लॅब', 'लैब'),
  'Electricity': ('वीज', 'बिजली'),
  'What for?': ('कशासाठी?', 'किसलिए?'),
  'How much?': ('किती?', 'कितना?'),
  'Branch': ('शाखा', 'शाखा'),
  'Note': ('टीप', 'टिप्पणी'),
  'Date': ('तारीख', 'तारीख'),
  'Enter amount': ('रक्कम टाका', 'रक़म डालें'),
  'Save #': ('# जतन करा', '# सेव करें'),
  'Expense saved': ('खर्च जतन झाला', 'खर्च सेव हो गया'),
  // To collect
  'To collect': ('येणे बाकी', 'लेना बाकी'),
  '# from # patients': ('#, # रुग्णांकडून', '#, # मरीज़ों से'),
  '# from # patient': ('#, # रुग्णाकडून', '#, # मरीज़ से'),
  'since # · # bills': ('# पासून · # बिले', '# से · # बिल'),
  '# bills': ('# बिले', '# बिल'),
  '# bill': ('# बिल', '# बिल'),
  'Remind': ('आठवण द्या', 'याद दिलाएँ'),
  'Received': ('मिळाले', 'मिल गए'),
  'Everyone has paid': ('सर्वांनी पैसे दिले आहेत', 'सभी ने पैसे दे दिए हैं'),
  // Day closing
  'Day closing': ('दिवसाचा हिशोब', 'दिन का हिसाब'),
  'Cash, UPI and card for the day': ('दिवसाचे रोख, UPI आणि कार्ड', 'दिन का नकद, UPI और कार्ड'),
  'Collected on this day': ('या दिवशी जमा', 'इस दिन जमा'),
  'From old dues': ('जुन्या बाकीतून', 'पुराने बाकी से'),
  'New dues': ('नवीन बाकी', 'नया बाकी'),
  'Cash in the drawer': ('गल्ल्यातील रोख', 'गल्ले में नकद'),
  'Count the cash and type it here': ('रोख मोजा आणि येथे टाका', 'नकद गिनें और यहाँ डालें'),
  'Close the day': ('दिवस बंद करा', 'दिन बंद करें'),
  'Close again': ('पुन्हा बंद करा', 'फिर से बंद करें'),
  'Day closed': ('दिवस बंद झाला', 'दिन बंद हुआ'),
  'Not closed yet': ('अजून बंद नाही', 'अभी बंद नहीं'),
  'Cash matches': ('रोख जुळते', 'नकद मिलता है'),
  '# short': ('# कमी', '# कम'),
  '# extra': ('# जास्त', '# ज़्यादा'),
  'No money came in on this day': ('या दिवशी पैसे जमा झाले नाहीत', 'इस दिन कोई पैसा जमा नहीं हुआ'),
  // Reports
  'Month by month': ('महिन्यानुसार', 'महीने के अनुसार'),
  'PDF': ('PDF', 'PDF'),
  'Excel': ('Excel', 'Excel'),
  'Patients seen': ('तपासलेले रुग्ण', 'देखे गए मरीज़'),
  'New patients': ('नवीन रुग्ण', 'नए मरीज़'),
  'After expenses': ('खर्चानंतर', 'खर्च के बाद'),
  'Visits each day': ('रोजच्या भेटी', 'रोज़ की विज़िट'),
  'Treatments done': ('केलेले उपचार', 'किए गए इलाज'),
  'No treatments this month': ('या महिन्यात उपचार नाहीत', 'इस महीने कोई इलाज नहीं'),
  'Branches': ('शाखा', 'शाखाएँ'),
  'In': ('जमा', 'जमा'),
  'Out': ('खर्च', 'खर्च'),
  'Owed': ('बाकी', 'बाकी'),
};
