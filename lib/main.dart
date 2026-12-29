import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'assessment_suite.dart';
import 'recovery_learning.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KeRiMindCareApp());
}

class KeRiMindCareApp extends StatelessWidget {
  const KeRiMindCareApp({super.key});
  static const teal = Color(0xFF527A5D);
  static const navy = Color(0xFF234236);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KeRi Mind Care',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF527A5D), brightness: Brightness.light).copyWith(
          primary: const Color(0xFF527A5D),
          onPrimary: Colors.white,
          secondary: const Color(0xFFD6B879),
          onSecondary: const Color(0xFF234236),
          surface: const Color(0xFFFFFEFA),
          onSurface: const Color(0xFF234236),
          onSurfaceVariant: const Color(0xFF43564A),
          outline: const Color(0xFFC9D4C5),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F4E9),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF7F4E9), foregroundColor: Color(0xFF234236), elevation: 0),
        cardTheme: CardThemeData(
          color: const Color(0xFFFFFEFA),
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE4E8D8))),
        ),
      ),
      home: const HomeShell(),
    );
  }
}

class Vault {
  static const secureKey = 'keri_mind_care_key_v1';
  static const dataKey = 'keri_mind_care_data_v1';
  final storage = const FlutterSecureStorage();
  final cipher = AesGcm.with256bits();

  Future<SecretKey> _key() async {
    var encoded = await storage.read(key: secureKey);
    if (encoded == null) {
      final key = await cipher.newSecretKey();
      encoded = base64UrlEncode(await key.extractBytes());
      await storage.write(key: secureKey, value: encoded);
    }
    return SecretKey(base64Url.decode(encoded));
  }

  Future<Map<String, dynamic>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(dataKey);
    if (value == null) return {'profile': <String, dynamic>{}, 'history': <dynamic>[]};
    final bytes = base64Url.decode(value);
    if (bytes.length < 29) throw const FormatException('Invalid local vault data');
    final box = SecretBox(
      bytes.sublist(12, bytes.length - 16),
      nonce: bytes.sublist(0, 12),
      mac: Mac(bytes.sublist(bytes.length - 16)),
    );
    final clear = await cipher.decrypt(box, secretKey: await _key());
    final decoded = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
    return {
      'profile': Map<String, dynamic>.from(decoded['profile'] as Map? ?? {}),
      'history': List<dynamic>.from(decoded['history'] as List? ?? []),
    };
  }

  Future<void> save(Map<String, dynamic> value) async {
    final prefs = await SharedPreferences.getInstance();
    final box = await cipher.encrypt(utf8.encode(jsonEncode(value)), secretKey: await _key());
    final packed = Uint8List.fromList([...box.nonce, ...box.cipherText, ...box.mac.bytes]);
    await prefs.setString(dataKey, base64UrlEncode(packed));
  }

  Future<void> erase() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(dataKey);
    await storage.delete(key: secureKey);
  }
}

class Question {
  const Question(this.en, this.hi);
  final String en;
  final String hi;
}

const questions = <Question>[
  Question('Little interest or pleasure in doing things', 'कुछ करने में बहुत कम दिलचस्पी या मज़ा आना'),
  Question('Feeling down, depressed, or hopeless', 'उदास, अवसादग्रस्त या निराश महसूस करना'),
  Question('Trouble falling or staying asleep, or sleeping too much', 'नींद आने या सोये रहने में परेशानी, या फिर बहुत अधिक सोना'),
  Question('Feeling tired or having little energy', 'थकान महसूस करना या बहुत कम ऊर्जा होना'),
  Question('Poor appetite or overeating', 'भूख कम लगना या ज़्यादा खाना'),
  Question('Feeling bad about yourself — or that you are a failure or have let yourself or your family down', 'अपने बारे में बुरा महसूस करना — या ऐसा लगना कि आप नाकाम हैं और आपने खुद को या अपने परिवार को निराश किया है'),
  Question('Trouble concentrating on things, such as reading or watching television', 'अखबार पढ़ने या टेलीविज़न देखने जैसी चीज़ों पर ध्यान देने में परेशानी'),
  Question('Moving or speaking so slowly that others could have noticed, or the opposite — being unusually restless or fidgety', 'इतना धीमे चलना-फिरना या बोलना कि लोगों का ध्यान जाए; या इसका उल्टा, सामान्य से काफी ज़्यादा बेचैन होकर हिलते-डुलते रहना'),
  Question('Thoughts that you would be better off dead, or of hurting yourself in some way', 'ऐसे विचार कि आप मर जाते तो अच्छा होता, या किसी तरह खुद को नुकसान पहुँचाने के विचार'),
];

const phq2Questions = <Question>[
  Question('Little interest or pleasure in doing things?', 'काम करने या पसंदीदा गतिविधियों में रुचि या आनंद कम होना?'),
  Question('Feeling down, depressed, or hopeless?', 'उदास, अवसादग्रस्त या निराश महसूस करना?'),
];

String phq2Band(int score, bool hi) => score >= 3
    ? (hi ? 'आगे विस्तृत आकलन सुझाया जाता है' : 'Further assessment suggested')
    : (hi ? 'इस शुरुआती जाँच में सीमा से नीचे' : 'Below initial screening threshold');

String phq2Guidance(int score, bool hi) => score >= 3
    ? (hi
        ? 'आपके जवाब बताते हैं कि अवसाद के लक्षणों का विस्तृत आकलन उपयोगी होगा। PHQ-9 पूरा करने या योग्य स्वास्थ्यकर्मी/मानसिक स्वास्थ्य विशेषज्ञ से बात करने पर विचार करें। यह परिणाम निदान नहीं है।'
        : 'Your answers suggest that a fuller assessment of depressive symptoms may be helpful. Consider completing the PHQ-9 or speaking with a qualified health professional. This result is not a diagnosis.')
    : (hi
        ? 'इस संक्षिप्त जाँच में स्कोर निर्धारित सीमा से नीचे है। यदि परेशानी बनी रहती है, बढ़ती है या रोजमर्रा के जीवन को प्रभावित करती है, तो सहायता लें। कम स्कोर होने पर भी मदद लेना उचित है।'
        : 'This brief screen is below its suggested threshold. If concerns persist, worsen, or affect daily life, seek support. A low score does not mean you cannot ask for help.');

String band(int score, bool hi) {
  if (score <= 4) return hi ? 'न्यूनतम लक्षण सीमा' : 'Minimal symptom range';
  if (score <= 9) return hi ? 'हल्की लक्षण सीमा' : 'Mild symptom range';
  if (score <= 14) return hi ? 'मध्यम लक्षण सीमा' : 'Moderate symptom range';
  if (score <= 19) return hi ? 'मध्यम से गंभीर लक्षण सीमा' : 'Moderately severe symptom range';
  return hi ? 'गंभीर लक्षण सीमा' : 'Severe symptom range';
}

String guidance(int score, bool hi) {
  if (score <= 4) return hi ? 'इस स्क्रीनिंग में आपके जवाबों से कम लक्षण दिखाई देते हैं। परेशानी बनी रहे या बढ़े तो सहायता लें।' : 'Your answers show few symptoms on this screen. Seek support if concerns persist or worsen.';
  if (score <= 9) return hi ? 'कुछ लक्षण मौजूद हो सकते हैं। जरूरत हो तो योग्य स्वास्थ्यकर्मी से बात करें।' : 'Some symptoms may be present. Speak with a qualified professional if needed.';
  if (score <= 14) return hi ? 'किसी योग्य मानसिक स्वास्थ्य विशेषज्ञ या डॉक्टर से बातचीत करना उचित रहेगा।' : 'Consider discussing these symptoms with a qualified mental health professional or doctor.';
  return hi ? 'कृपया जल्द किसी योग्य विशेषज्ञ या डॉक्टर से संपर्क करें। Tele-MANAS 14416 पर भी बात कर सकते हैं।' : 'Please contact a qualified professional or doctor soon. You can also call Tele-MANAS at 14416.';
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final vault = Vault();
  bool hi = true;
  bool loading = true;
  bool consent = false;
  int tab = 0;
  bool takingTest = false;
  bool takingPhq2 = false;
  int phq2QuestionIndex = 0;
  int _phq2ParticipantAge = 18;
  List<int?> phq2Answers = List<int?>.filled(2, null);
  bool showLatestReport = false;
  int questionIndex = 0;
  int _phq9ParticipantAge = 18;
  List<int?> answers = List<int?>.filled(9, null);
  Map<String, dynamic> data = {'profile': <String, dynamic>{}, 'history': <dynamic>[]};
  Map<String, dynamic>? latest;

  String tr(String hindi, String english) => hi ? hindi : english;

  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      consent = prefs.getBool('kcm_consent') ?? false;
      hi = (prefs.getString('kcm_language') ?? 'hi') == 'hi';
      data = await vault.load();
    } catch (_) {
      data = {'profile': <String, dynamic>{}, 'history': <dynamic>[]};
    }
    if (mounted) setState(() => loading = false);
    if (!consent && mounted) WidgetsBinding.instance.addPostFrameCallback((_) => showDisclaimer());
  }

  Future<void> showDisclaimer() async {
    bool checked = false;
    bool dialogHi = hi;
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
        icon: const Icon(Icons.health_and_safety_outlined, color: KeRiMindCareApp.teal, size: 38),
        title: Text(dialogHi ? 'महत्वपूर्ण स्वास्थ्य सूचना' : 'Important health notice'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(
            alignment: Alignment.center,
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment<bool>(value: true, label: Text('हिंदी')),
                ButtonSegment<bool>(value: false, label: Text('English')),
              ],
              selected: <bool>{dialogHi},
              onSelectionChanged: (selection) => refresh(() => dialogHi = selection.first),
              showSelectedIcon: false,
            ),
          ),
          const SizedBox(height: 16),
          Text(dialogHi
            ? 'KeRi Mind Care केवल शैक्षिक जानकारी और शुरुआती स्क्रीनिंग के लिए है। यह डॉक्टर, मनोचिकित्सक या क्लिनिकल साइकोलॉजिस्ट का विकल्प नहीं है। ऐप का स्कोर किसी बीमारी का निदान नहीं करता।'
            : 'KeRi Mind Care is for education and preliminary screening only. It is not a substitute for a doctor, psychiatrist, or clinical psychologist. An app score does not diagnose a condition.'),
          const SizedBox(height: 12),
          Text(dialogHi
            ? 'यदि आपको खुद को नुकसान पहुँचाने के विचार आ रहे हैं या आप तत्काल खतरे में हैं, तो अकेले न रहें। किसी भरोसेमंद व्यक्ति, नजदीकी अस्पताल, 112 या Tele-MANAS 14416 से संपर्क करें। नाबालिगों की स्क्रीनिंग उचित अभिभावक की सहमति/भागीदारी और पेशेवर मार्गदर्शन के साथ होनी चाहिए।'
            : 'If you are thinking of harming yourself or are in immediate danger, do not stay alone. Contact a trusted person, a nearby hospital, emergency number 112, or Tele-MANAS 14416. Screening of minors should include appropriate guardian consent/involvement and professional guidance.'),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: checked,
            onChanged: (v) => refresh(() => checked = v ?? false),
            title: Text(dialogHi ? 'मैंने सूचना पढ़ ली है।' : 'I have read and understood this notice.'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ])),
        actions: [FilledButton(onPressed: checked ? () => Navigator.pop(dialogContext, true) : null, child: Text(dialogHi ? 'आगे बढ़ें' : 'Continue'))],
      )),
    );
    if (accepted == true) {
      consent = true;
      hi = dialogHi;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('kcm_consent', true);
      await prefs.setString('kcm_language', hi ? 'hi' : 'en');
      if (mounted) setState(() {});
    }
  }

  Future<void> persist() async {
    try {
      await vault.save(data);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('सुरक्षित स्थानीय संग्रह उपलब्ध नहीं है।', 'Secure local storage is unavailable.'))));
    }
  }

  int? get age => int.tryParse((data['profile'] as Map)['age']?.toString() ?? '');

  void startPhq2(int participantAge) {
    if (participantAge < 18) return;
    _phq2ParticipantAge = participantAge;
    setState(() {
      phq2Answers = List<int?>.filled(2, null);
      phq2QuestionIndex = 0;
      takingPhq2 = true;
      takingTest = false;
      showLatestReport = false;
      tab = 1;
      latest = null;
    });
  }

  Future<void> finishPhq2() async {
    if (phq2Answers.length != 2 || phq2Answers.any((answer) => answer == null)) return;
    final score = phq2Answers.fold<int>(0, (sum, answer) => sum + (answer ?? 0));
    final result = <String, dynamic>{
      'test': 'PHQ-2',
      'age': _phq2ParticipantAge,
      'score': score,
      'maxScore': 6,
      'band': phq2Band(score, hi),
      'date': DateTime.now().toIso8601String(),
      'safetyFlag': false,
      'answers': phq2Answers.map((answer) => answer ?? 0).toList(),
    };
    final history = List<dynamic>.from(data['history'] as List? ?? []);
    history.insert(0, result);
    data['history'] = history.take(30).toList();
    latest = result;
    takingPhq2 = false;
    showLatestReport = true;
    if (mounted) setState(() {});
    await persist();
  }

  void startTest(int participantAge) {
    _phq9ParticipantAge = participantAge;
    if (participantAge < 18) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('पहले प्रोफाइल में 18 वर्ष या उससे अधिक आयु दर्ज करें।', 'Please enter an age of 18 or above in Profile first.'))));
      setState(() => tab = 4);
      return;
    }
    setState(() {
      answers = List<int?>.filled(9, null);
      questionIndex = 0;
      takingTest = true;
      showLatestReport = false;
      tab = 1;
      latest = null;
    });
  }

  Future<void> finishTest() async {
    final score = answers.fold<int>(0, (sum, item) => sum + (item ?? 0));
    final safety = (answers[8] ?? 0) > 0;
    final result = <String, dynamic>{
      'test': 'PHQ-9',
      'age': _phq9ParticipantAge,
      'score': score,
      'band': band(score, hi),
      'date': DateTime.now().toIso8601String(),
      'safetyFlag': safety,
      'answers': answers.map((e) => e ?? 0).toList(),
    };
    final history = List<dynamic>.from(data['history'] as List? ?? []);
    history.insert(0, result);
    data['history'] = history.take(30).toList();
    latest = result;
    takingTest = false;
    showLatestReport = true;
    // Render the report immediately; never wait for local persistence to finish.
    if (mounted) setState(() {});
    await persist();
    if (safety && mounted) safetyDialog();
  }

  void safetyDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.favorite, color: Colors.red, size: 38),
        title: Text(tr('आपकी सुरक्षा सबसे जरूरी है', 'Your safety matters most')),
        content: Text(tr(
          'आपने खुद को नुकसान पहुँचाने या मर जाने से जुड़े विचारों की सूचना दी है। यह जवाब अपने आप में निदान नहीं है, लेकिन इसे गंभीरता से लेना जरूरी है। कृपया अभी किसी भरोसेमंद व्यक्ति को बताएं और जल्द किसी योग्य पेशेवर से बात करें। यदि तत्काल खतरा है, अकेले न रहें; 112 या नजदीकी अस्पताल से मदद लें। Tele-MANAS: 14416 (24×7)।',
          'You indicated thoughts related to self-harm or being better off dead. This is not a diagnosis, but it deserves prompt attention. Tell a trusted person now and speak with a qualified professional soon. If in immediate danger, do not stay alone; call 112 or go to the nearest hospital. Tele-MANAS: 14416 (24×7).',
        )),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('समझ गया/गई', 'I understand')))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final labels = [tr('होम', 'Home'), tr('आकलन', 'Assess'), tr('जानकारी', 'Learn'), tr('मदद', 'MindCare'), tr('प्रोफाइल', 'Profile')];
    final pages = [homePage(), assessmentPage(), learnPage(), carePage(), profilePage()];
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: KeRiMindCareApp.teal.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.spa_rounded, color: KeRiMindCareApp.teal)),
          const SizedBox(width: 10),
          const Text('KeRi Mind Care', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        ]),
        actions: [TextButton(onPressed: () => setState(() => hi = !hi), child: Text(hi ? 'EN' : 'हिं')), const SizedBox(width: 8)],
      ),
      body: loading ? const Center(child: CircularProgressIndicator()) : Column(children: [
        Expanded(child: takingPhq2 ? phq2Page() : takingTest ? testPage() : showLatestReport && latest != null
          ? AssessmentReportPage(record: latest!, hindi: hi, onClose: () => setState(() { showLatestReport = false; tab = 1; }))
          : pages[tab]),
        Padding(padding: const EdgeInsets.only(bottom: 7, top: 2), child: Text(
          'Developed by Shartendu  •  ' + tr('मन को समझें, खुद का साथ दें।', 'Understand your mind. Be kind to yourself.'),
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: const Color(0xFF526457)),
        )),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() { takingTest = false; takingPhq2 = false; showLatestReport = false; tab = index; }),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: labels[0]),
          NavigationDestination(icon: const Icon(Icons.fact_check_outlined), selectedIcon: const Icon(Icons.fact_check), label: labels[1]),
          NavigationDestination(icon: const Icon(Icons.menu_book_outlined), selectedIcon: const Icon(Icons.menu_book), label: labels[2]),
          NavigationDestination(icon: const Icon(Icons.volunteer_activism_outlined), selectedIcon: const Icon(Icons.volunteer_activism), label: labels[3]),
          NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: labels[4]),
        ],
      ),
    );
  }

  Widget page(Widget child) => SafeArea(child: Center(
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 920),
      child: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 22), children: [child]),
    ),
  ));

  Widget heading(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Text(subtitle, style: const TextStyle(color: const Color(0xFF526457))),
    ]),
  );

  Widget feature(IconData icon, String title, String subtitle, VoidCallback action, {String? tag}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Card(child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(backgroundColor: KeRiMindCareApp.teal.withValues(alpha: .10), child: Icon(icon, color: KeRiMindCareApp.teal)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
      trailing: tag == null ? const Icon(Icons.chevron_right) : Text(tag, style: const TextStyle(fontSize: 11, color: KeRiMindCareApp.teal, fontWeight: FontWeight.bold)),
      onTap: action,
    )),
  );

  Widget info(String title, String body, IconData icon, {bool warning = false}) => Container(
    width: double.infinity, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: warning ? const Color(0xFFFFF3E9) : const Color(0xFFE4E8D8),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: warning ? const Color(0xFFF2D4BC) : const Color(0xFFC9D4C5)),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: warning ? Colors.deepOrange : KeRiMindCareApp.teal),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(body, style: const TextStyle(height: 1.4)),
      ])),
    ]),
  );

  Widget section(String title, List<String> items) => Card(child: Padding(
    padding: const EdgeInsets.all(18),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      ...items.map((item) => Padding(padding: const EdgeInsets.only(bottom: 9), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.check_circle_outline, color: KeRiMindCareApp.teal, size: 19),
        const SizedBox(width: 9),
        Expanded(child: Text(item, style: const TextStyle(height: 1.35))),
      ]))),
    ]),
  ));


  void _showAssessmentGuide({
    required String title, required String audience, required String measures,
    required String possibleSignals, required String limitation,
  }) {
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.menu_book_rounded, color: KeRiMindCareApp.teal, size: 32),
      title: Text(title),
      content: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('किसके लिए','Who it is for'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4), Text(audience),
        const SizedBox(height: 12),
        Text(tr('क्या मापता है','What it measures'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4), Text(measures),
        const SizedBox(height: 12),
        Text(tr('किन संकेतों पर ध्यान दिलाता है','What it may indicate'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4), Text(possibleSignals),
        const SizedBox(height: 12),
        Text(tr('महत्वपूर्ण सीमा','Important limitation'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4), Text(limitation),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr('बंद करें','Close')))],
    ));
  }

  Widget _guideCard(String id, String hiTitle, String enTitle, String hiAge, String enAge,
      String hiMeasures, String enMeasures, String hiSignals, String enSignals) =>
    feature(Icons.fact_check_outlined, id + ' • ' + tr(hiTitle, enTitle),
      tr(hiAge, enAge), () => _showAssessmentGuide(
        title: id + ' • ' + tr(hiTitle, enTitle),
        audience: tr(hiAge, enAge),
        measures: tr(hiMeasures, enMeasures),
        possibleSignals: tr(hiSignals, enSignals),
        limitation: tr('यह शुरुआती स्क्रीनिंग का साधन है, निदान नहीं। परिणाम को व्यक्ति की परिस्थिति के साथ समझें और चिंता बने रहने पर योग्य विशेषज्ञ से सलाह लें।',
          'This is a preliminary screening tool, not a diagnosis. Interpret the result in context and consult a qualified professional if concerns persist.'),
      ));

  Widget assessmentGuideSection() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const SizedBox(height: 18),
    Text(tr('सभी टेस्ट के बारे में जानें','Know your assessments'),
      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
    const SizedBox(height: 5),
    Text(tr('किस टेस्ट का क्या उद्देश्य है और वह किन पहलुओं को समझने में मदद करता है।',
      'Learn who each assessment is for and what it is designed to explore.'),
      style: const TextStyle(color: const Color(0xFF526457))),
    const SizedBox(height: 12),
    _guideCard('PHQ-9','अवसाद के लक्षण','Depression symptoms','वयस्कों के लिए; पिछले दो सप्ताह के अनुभवों पर आधारित।','For adults; asks about experiences over the previous two weeks.','मनोदशा, रुचि, नींद, ऊर्जा, भूख, एकाग्रता और आत्म-हानि संबंधी विचार।','Mood, interest, sleep, energy, appetite, concentration and thoughts of self-harm.','अवसाद से जुड़े लक्षणों की गंभीरता और सुरक्षा संबंधी चिंता।','Severity of depressive symptoms and possible safety concerns.'),
    _guideCard('PHQ-2','अवसाद की शुरुआती जाँच','Initial depression screen','वयस्कों के लिए दो प्रश्नों वाली संक्षिप्त स्क्रीनिंग।','A brief two-item screen for adults.','रुचि या आनंद में कमी और उदासी/निराशा।','Reduced interest or pleasure and low mood or hopelessness.','आगे विस्तृत अवसाद आकलन की जरूरत का संकेत।','Whether a fuller depression assessment may be needed.'),
    _guideCard('GAD-2','चिंता की शुरुआती जाँच','Initial anxiety screen','वयस्कों के लिए संक्षिप्त स्क्रीनिंग।','A brief screen for adults.','घबराहट और चिंता पर नियंत्रण की कठिनाई।','Nervousness and difficulty controlling worry.','आगे विस्तृत चिंता आकलन की जरूरत का संकेत।','Whether a fuller anxiety assessment may be needed.'),
    _guideCard('GAD-7','सामान्यीकृत चिंता के लक्षण','General anxiety symptoms','वयस्कों के लिए।','For adults.','चिंता, बेचैनी, अत्यधिक चिंता और उससे जुड़ी कठिनाइयाँ।','Worry, nervousness, restlessness and related difficulties.','चिंता के लक्षणों का स्तर और आगे सहायता की जरूरत।','Level of anxiety symptoms and possible need for support.'),
    _guideCard('DASS-21','अवसाद, चिंता और तनाव','Depression, anxiety and stress','वयस्कों के लिए।','For adults.','पिछले सप्ताह के अवसाद, चिंता और तनाव के लक्षण अलग-अलग।','Depression, anxiety and stress symptoms over the past week, reported separately.','तीनों क्षेत्रों में किसमें अधिक परेशानी हो सकती है।','Which of the three areas may be causing greater difficulty.'),
    _guideCard('GDS-15','बुजुर्गों में मनोदशा','Mood in older adults','आमतौर पर 60 वर्ष और उससे अधिक आयु के लोगों के लिए।','Typically for adults aged 60 and older.','बुजुर्गों में उदासी, रुचि, ऊर्जा और जीवन के प्रति दृष्टिकोण।','Mood, interest, energy and outlook in older adults.','अवसाद संबंधी लक्षणों पर आगे बातचीत की जरूरत।','Whether depressive symptoms may warrant follow-up.'),
    _guideCard('GDS-30','बुजुर्गों में मनोदशा • विस्तृत','Mood in older adults • Long form','आमतौर पर 60 वर्ष और उससे अधिक आयु के लोगों के लिए।','Typically for adults aged 60 and older.','GDS-15 की तुलना में अधिक प्रश्नों के माध्यम से मनोदशा संबंधी अनुभव।','Mood-related experiences explored with more items than GDS-15.','अवसाद संबंधी लक्षणों की विस्तृत शुरुआती पड़ताल।','A broader preliminary look at depressive symptoms.'),
    _guideCard('PSC-17','बच्चों का व्यवहार और भावनाएँ','Child behavior and emotions','4–17 वर्ष के बच्चों के लिए; अभिभावक/देखभालकर्ता जवाब देते हैं।','For children aged 4–17; a parent or caregiver responds.','ध्यान, बाहरी व्यवहार और आंतरिक भावनात्मक कठिनाइयाँ।','Attention, externalizing behavior and internal emotional concerns.','ध्यान, व्यवहार या भावनात्मक क्षेत्र में आगे मूल्यांकन की जरूरत।','Whether attention, behavior or emotional concerns may need follow-up.'),
    _guideCard('PSC-35','बच्चों का व्यापक व्यवहार आकलन','Broad child psychosocial screen','4–16 वर्ष के बच्चों के लिए; अभिभावक/देखभालकर्ता जवाब देते हैं।','For children aged 4–16; a parent or caregiver responds.','बच्चे के व्यवहार, भावनाओं, स्कूल और सामाजिक कामकाज से जुड़े संकेत।','Behavioral, emotional, school and social functioning concerns.','बच्चे के कामकाज में ऐसी कठिनाइयाँ जिन पर आगे चर्चा उपयोगी हो।','Difficulties in a child’s functioning that may benefit from follow-up.'),
    _guideCard('PHQ-A','किशोरों में अवसाद के लक्षण','Adolescent depression symptoms','11–17 वर्ष के किशोरों के लिए।','For adolescents aged 11–17.','पिछले दो सप्ताह के मनोदशा, रुचि, नींद, ऊर्जा और सुरक्षा संबंधी अनुभव।','Mood, interest, sleep, energy and safety-related experiences over two weeks.','अवसाद के लक्षण और आत्म-हानि संबंधी विचारों पर तत्काल ध्यान।','Depressive symptoms and self-harm thoughts that need prompt attention.'),
    _guideCard('CES-D','अवसाद संबंधी अनुभव','Depressive experiences','16 वर्ष और उससे अधिक आयु के लिए।','For people aged 16 and older.','पिछले सप्ताह के मनोदशा और व्यवहार संबंधी अनुभव।','Mood and behavior experiences during the previous week.','अवसाद से जुड़े लक्षणों की अधिकता का संकेत।','Possible elevation in depressive symptoms.'),
    _guideCard('SCARED • Child','बच्चों/किशोरों की चिंता','Child/adolescent anxiety','8–18 वर्ष; बच्चा/किशोर स्वयं जवाब देता है।','Ages 8–18; completed by the child or adolescent.','घबराहट, सामान्य चिंता, अलगाव, सामाजिक चिंता और स्कूल से जुड़ी आशंकाएँ।','Panic, generalized, separation, social and school-related anxiety.','चिंता के अलग-अलग क्षेत्रों में कठिनाइयों का संकेत।','Possible difficulties across different anxiety domains.'),
    _guideCard('SCARED • Parent','अभिभावक द्वारा चिंता आकलन','Parent-reported anxiety','8–18 वर्ष के बच्चे के अभिभावक/देखभालकर्ता के लिए।','For a parent or caregiver of a child aged 8–18.','अभिभावक की नजर से बच्चे की चिंता संबंधी प्रतिक्रियाएँ।','A parent or caregiver’s report of a child’s anxiety-related responses.','बच्चे की चिंता के क्षेत्रों पर आगे मूल्यांकन की जरूरत।','Whether a child’s anxiety concerns may need further evaluation.'),
    const SizedBox(height: 8),
    info(tr('ध्यान दें','Please note'), tr('ये सभी प्रश्नावलियाँ शुरुआती स्क्रीनिंग के लिए हैं। किसी भी स्कोर से अकेले बीमारी का निदान नहीं होता।','These questionnaires are for preliminary screening. No score alone establishes a diagnosis.'), Icons.info_outline),
  ]);

  String? _homeMood;

  void _showAssessmentGuideLibrary() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(tr('सभी आकलनों की जानकारी', 'Assessment guide library'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
                IconButton(onPressed: () => Navigator.pop(dialogContext), icon: const Icon(Icons.close)),
              ]),
              assessmentGuideSection(),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _homeAction(IconData icon, String titleHi, String titleEn,
      String subtitleHi, String subtitleEn, int destination, {String? label}) =>
    Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE4E8D8),
          child: Icon(icon, color: KeRiMindCareApp.navy),
        ),
        title: Text(tr(titleHi, titleEn), style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(tr(subtitleHi, subtitleEn)),
        trailing: label == null
          ? const Icon(Icons.arrow_forward_ios_rounded, size: 16)
          : Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: KeRiMindCareApp.teal)),
        onTap: () => setState(() => tab = destination),
      ),
    );

  Widget _moodCheckIn() {
    final moodOptions = <(String, String, String)>[
      ('good', '🙂', tr('अच्छा', 'Good')),
      ('okay', '😐', tr('ठीक-ठाक', 'Okay')),
      ('low', '😟', tr('परेशान', 'Low')),
      ('overwhelmed', '😔', tr('बहुत भारी', 'Overwhelmed')),
    ];
    String title = '';
    String message = '';
    String actionLabel = '';
    IconData actionIcon = Icons.arrow_forward_rounded;
    int? destination;
    switch (_homeMood) {
      case 'good':
        title = tr('अच्छा लगा सुनकर!', 'Glad to hear that!');
        message = tr(
          'इस अच्छे एहसास को थोड़ा समय दें। आज की कोई एक अच्छी बात याद करें या उसे किसी अपने के साथ बाँटें।',
          'Give this good feeling a little space. Notice one good thing about today, or share it with someone you care about.',
        );
        actionLabel = tr('आज की अच्छी बात याद करें', 'Reflect on one good thing');
        actionIcon = Icons.favorite_border_rounded;
        break;
      case 'okay':
        title = tr('ठीक-ठाक होना भी ठीक है।', 'It is okay to feel just okay.');
        message = tr(
          'अपने ऊपर दबाव न डालें। थोड़ा पानी पिएँ, आराम से साँस लें और आज के लिए एक छोटा, आसान काम चुनें।',
          'There is no need to put pressure on yourself. Have some water, take a gentle breath, and choose one small, manageable task for today.',
        );
        actionLabel = tr('छोटे अभ्यास देखें', 'Explore simple practices');
        destination = 2;
        actionIcon = Icons.self_improvement_rounded;
        break;
      case 'low':
        title = tr('लगता है आज कुछ मुश्किल है।', 'It sounds like today feels difficult.');
        message = tr(
          'आपको यह सब अकेले संभालने की जरूरत नहीं। किसी भरोसेमंद व्यक्ति से बात करें और अभी के लिए 5-4-3-2-1 ग्राउंडिंग अभ्यास आजमाएँ।',
          'You do not have to handle everything alone. Consider talking with someone you trust, and try the 5-4-3-2-1 grounding practice for now.',
        );
        actionLabel = tr('ग्राउंडिंग और सहायक अभ्यास', 'Grounding and supportive practices');
        destination = 2;
        actionIcon = Icons.spa_outlined;
        break;
      case 'overwhelmed':
        title = tr('अभी आपको सहारे की जरूरत हो सकती है।', 'You may need some support right now.');
        message = tr(
          'कृपया अकेले न रहें। किसी भरोसेमंद व्यक्ति को अभी बताएं। Tele-MANAS 14416 पर बात कर सकते हैं। तत्काल खतरा हो तो 112 या नजदीकी अस्पताल से मदद लें।',
          'Please do not stay alone. Tell someone you trust now. You can call Tele-MANAS at 14416. If you are in immediate danger, call 112 or go to the nearest hospital.',
        );
        actionLabel = tr('सहायता के विकल्प देखें', 'View support options');
        destination = 3;
        actionIcon = Icons.support_agent_rounded;
        break;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('आज आपका मन कैसा है?', 'How are you feeling today?'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text(tr('कोई सही या गलत जवाब नहीं। बस अपने एहसास को पहचानें।',
            'There is no right or wrong answer. Just notice how you feel.'),
            style: const TextStyle(color: Color(0xFF526457))),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final item in moodOptions)
              ChoiceChip(
                label: Text(item.$2 + '  ' + item.$3),
                selected: _homeMood == item.$1,
                onSelected: (selected) => setState(() => _homeMood = selected ? item.$1 : null),
              ),
          ]),
          if (_homeMood != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE4E8D8),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFC9D4C5)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 6),
                Text(message, style: const TextStyle(height: 1.45)),
                const SizedBox(height: 10),
                if (_homeMood == 'good')
                  OutlinedButton.icon(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        icon: const Icon(Icons.favorite_outline_rounded, color: KeRiMindCareApp.teal),
                        title: Text(tr('आज की एक अच्छी बात', 'One good thing about today')),
                        content: Text(tr(
                          'आज किस छोटी या बड़ी बात ने आपको अच्छा महसूस कराया? मन ही मन उसे याद करें या चाहें तो किसी अपने के साथ बाँटें।',
                          'What is one small or big thing that made you feel good today? Take a moment to remember it, or share it with someone you care about.',
                        )),
                        actions: [TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: Text(tr('ठीक है', 'Done')),
                        )],
                      ),
                    ),
                    icon: Icon(actionIcon),
                    label: Text(actionLabel),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: destination == null ? null : () => setState(() => tab = destination!),
                    icon: Icon(actionIcon),
                    label: Text(actionLabel),
                  ),
              ]),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _homeMood = null),
                child: Text(tr('चयन हटाएँ', 'Clear selection')),
              ),
            ),
          ],
          const SizedBox(height: 2),
          Text(tr('यह चयन केवल इसी स्क्रीन पर रहता है; इसे रिकॉर्ड या साझा नहीं किया जाता।',
            'This selection stays on this screen; it is not recorded or shared.'),
            style: const TextStyle(fontSize: 11, color: Color(0xFF526457))),
        ]),
      ),
    );
  }

  Widget homePage() => page(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF234236), Color(0xFF527A5D)]),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('आप अकेले नहीं हैं', 'You are not alone'), style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 8),
        Text(tr('मन को समझें,\nखुद का साथ दें।', 'Understand your mind.\nBe kind to yourself.'),
          style: const TextStyle(color: Colors.white, fontSize: 28, height: 1.2, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text(tr('छोटा कदम भी आगे बढ़ने की शुरुआत है।', 'Even a small step can be a beginning.'),
          style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 18),
        FilledButton.tonalIcon(
          onPressed: () => setState(() => tab = 1),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(tr('आकलन शुरू करें', 'Start assessment')),
        ),
      ]),
    ),
    const SizedBox(height: 20),
    _moodCheckIn(),
    const SizedBox(height: 18),
    Text(tr('अभी आपको किस चीज़ की जरूरत है?', 'What would help you right now?'),
      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
    const SizedBox(height: 8),
    _homeAction(Icons.spa_outlined, 'मन को थोड़ा शांत करना है', 'I need a moment to settle',
      'ग्राउंडिंग और छोटे Self-help अभ्यास', 'Grounding and short self-help practices', 3),
    _homeAction(Icons.directions_walk_rounded, 'आज एक छोटा कदम उठाना है', 'I want to take one small step',
      'सरल गतिविधियाँ और रोजमर्रा के अभ्यास', 'Simple activities and everyday practices', 2),
    _homeAction(Icons.chat_bubble_outline_rounded, 'किसी से बात करना चाहता/चाहती हूँ', 'I would like to talk to someone',
      'सहायता के विकल्प और Tele-MANAS', 'Support options and Tele-MANAS', 3),
    const SizedBox(height: 14),
    Text(tr('अपने मन को समझें', 'Understand your mind'),
      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
    const SizedBox(height: 8),
    _homeAction(Icons.fact_check_outlined, 'मानसिक स्वास्थ्य आकलन', 'Mental health assessments',
      'उपयुक्त शुरुआती प्रश्नावली चुनें', 'Choose an appropriate screening questionnaire', 1),
    _homeAction(Icons.menu_book_outlined, 'मानसिक स्वास्थ्य के बारे में जानें', 'Learn about mental well-being',
      'वीडियो, जानकारी और Recovery Learning Centre', 'Videos, information and the Recovery Learning Centre', 2),
    _homeAction(Icons.library_books_outlined, 'सभी टेस्ट के बारे में जानें', 'Understand all assessments',
      'हर प्रश्नावली का उद्देश्य, उपयोग और सीमाएँ', 'Purpose, intended use and limitations of each tool', 1,
      label: tr('गाइड', 'GUIDE')),
    const SizedBox(height: 14),
    Text(tr('अपनी देखभाल और सहायता', 'Care and support'),
      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
    const SizedBox(height: 8),
    _homeAction(Icons.self_improvement_rounded, 'अपनी देखभाल के अभ्यास', 'Everyday self-care',
      'नींद, गतिविधि, संगीत और आत्म-करुणा', 'Sleep, activity, music and self-compassion', 2),
    _homeAction(Icons.support_agent_rounded, 'विशेषज्ञ की मदद कब लें?', 'When to seek professional help',
      'लक्षण बने रहें या सुरक्षा की चिंता हो तो सहायता लें', 'Seek help if symptoms persist or safety is a concern', 3),
    const SizedBox(height: 12),
    OutlinedButton.icon(
      onPressed: _showAssessmentGuideLibrary,
      icon: const Icon(Icons.menu_book_outlined),
      label: Text(tr('आकलन गाइड लाइब्रेरी खोलें', 'Open assessment guide library')),
    ),
    const SizedBox(height: 12),
    info(tr('एक जरूरी बात', 'A gentle reminder'),
      tr('स्कोर आपकी पहचान नहीं है। यह केवल आपके जवाबों का शुरुआती संकेत है, निदान नहीं।',
        'A score does not define you. It is an initial indication based on your answers, not a diagnosis.'),
      Icons.info_outline),
    if (latest != null) ...[const SizedBox(height: 18), resultCard(latest!)],
  ]));

  Widget assessmentPage() => AssessmentSuitePage(
    age: age,
    hindi: hi,
    onStartPhq9: startTest,
    onStartPhq2: startPhq2,
    onCompleted: (result) async {
      final history = List<dynamic>.from(data['history'] as List? ?? []);
      history.insert(0, result);
      data['history'] = history.take(30).toList();
      await persist();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('रिपोर्ट सुरक्षित की गई।', 'Assessment saved securely.'))),
        );
      }
    },
  );

  Widget phq2Page() {
    final q = phq2Questions[phq2QuestionIndex];
    final options = hi
        ? ['बिल्कुल नहीं', 'कई दिन', 'आधे से अधिक दिन', 'लगभग हर दिन']
        : ['Not at all', 'Several days', 'More than half the days', 'Nearly every day'];
    final progress = (phq2QuestionIndex + 1) / 2;
    return page(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        IconButton(
          onPressed: () => setState(() => takingPhq2 = false),
          icon: const Icon(Icons.close),
        ),
        Expanded(child: Text(
          'PHQ-2  •  ' + tr('प्रश्न ', 'Question ') + (phq2QuestionIndex + 1).toString() + '/2',
          style: const TextStyle(fontWeight: FontWeight.bold),
        )),
        Text((progress * 100).round().toString() + '%'),
      ]),
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LinearProgressIndicator(value: progress, minHeight: 7),
      ),
      const SizedBox(height: 24),
      Text(
        tr('पिछले 2 सप्ताहों में, आप इन समस्याओं से कितनी बार परेशान रहे/रही हैं?',
           'Over the last 2 weeks, how often have you been bothered by these problems?'),
        style: const TextStyle(color: const Color(0xFF526457)),
      ),
      const SizedBox(height: 18),
      Card(child: Padding(
        padding: const EdgeInsets.all(22),
        child: Text(hi ? q.hi : q.en,
          style: const TextStyle(fontSize: 21, height: 1.4, fontWeight: FontWeight.w700)),
      )),
      const SizedBox(height: 12),
      ...List.generate(4, (i) => Card(child: RadioListTile<int>(
        value: i,
        groupValue: phq2Answers[phq2QuestionIndex],
        onChanged: (value) => setState(() => phq2Answers[phq2QuestionIndex] = value),
        title: Text(options[i]),
      ))),
      const SizedBox(height: 18),
      Row(children: [
        OutlinedButton.icon(
          onPressed: phq2QuestionIndex == 0
              ? null
              : () => setState(() => phq2QuestionIndex--),
          icon: const Icon(Icons.arrow_back),
          label: Text(tr('पिछला', 'Back')),
        ),
        const Spacer(),
        FilledButton.icon(
          onPressed: phq2Answers[phq2QuestionIndex] == null ? null : () {
            if (phq2QuestionIndex == 0) {
              setState(() => phq2QuestionIndex = 1);
            } else {
              finishPhq2();
            }
          },
          icon: Icon(phq2QuestionIndex == 1 ? Icons.check : Icons.arrow_forward),
          label: Text(phq2QuestionIndex == 1
              ? tr('परिणाम देखें', 'See result')
              : tr('अगला', 'Next')),
        ),
      ]),
      const SizedBox(height: 16),
      info(
        tr('आपकी निजता', 'Your privacy'),
        tr('जवाब एन्क्रिप्टेड स्थानीय संग्रह में रखे जाते हैं। ऐप में सर्वर अपलोड या क्लाउड सिंक नहीं है।',
           'Answers are stored in encrypted local storage. The app has no server upload or cloud sync.'),
        Icons.lock_outline,
      ),
      const SizedBox(height: 10),
      info(
        tr('महत्वपूर्ण', 'Important'),
        tr('यह दो प्रश्नों वाली शुरुआती स्क्रीनिंग है, निदान नहीं। स्कोर 3 या अधिक होने पर PHQ-9 जैसे विस्तृत आकलन पर विचार करें।',
           'This is a two-item initial screen, not a diagnosis. A score of 3 or more suggests considering a fuller assessment such as the PHQ-9.'),
        Icons.info_outline,
      ),
    ]));
  }

  Widget testPage() {
    final q = questions[questionIndex];
    final options = hi ? ['बिल्कुल नहीं', 'कई दिन', 'आधे से अधिक दिन', 'लगभग हर दिन'] : ['Not at all', 'Several days', 'More than half the days', 'Nearly every day'];
    return page(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        IconButton(onPressed: () => setState(() => takingTest = false), icon: const Icon(Icons.close)),
        Expanded(child: Text('PHQ-9  •  ' + tr('प्रश्न ', 'Question ') + (questionIndex + 1).toString() + '/9', style: const TextStyle(fontWeight: FontWeight.bold))),
        Text(((questionIndex + 1) / 9 * 100).round().toString() + '%'),
      ]),
      ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: (questionIndex + 1) / 9, minHeight: 7)),
      const SizedBox(height: 24),
      Text(tr('पिछले 2 सप्ताहों में, आप इस समस्या से कितनी बार परेशान रहे/रही हैं?', 'Over the last 2 weeks, how often have you been bothered by this problem?'), style: const TextStyle(color: const Color(0xFF526457))),
      const SizedBox(height: 18),
      Card(child: Padding(padding: const EdgeInsets.all(22), child: Text(hi ? q.hi : q.en, style: const TextStyle(fontSize: 21, height: 1.4, fontWeight: FontWeight.w700)))),
      const SizedBox(height: 12),
      ...List.generate(4, (i) => Card(child: RadioListTile<int>(
        value: i, groupValue: answers[questionIndex],
        onChanged: (v) => setState(() => answers[questionIndex] = v),
        title: Text(options[i]),
      ))),
      const SizedBox(height: 18),
      Row(children: [
        OutlinedButton.icon(onPressed: questionIndex == 0 ? null : () => setState(() => questionIndex--), icon: const Icon(Icons.arrow_back), label: Text(tr('पिछला', 'Back'))),
        const Spacer(),
        FilledButton.icon(
          onPressed: answers[questionIndex] == null ? null : () {
            if (questionIndex < 8) { setState(() => questionIndex++); } else { finishTest(); }
          },
          icon: Icon(questionIndex == 8 ? Icons.check : Icons.arrow_forward),
          label: Text(questionIndex == 8 ? tr('परिणाम देखें', 'See result') : tr('अगला', 'Next')),
        ),
      ]),
      const SizedBox(height: 16),
      info(tr('आपकी निजता', 'Your privacy'), tr('जवाब एन्क्रिप्टेड स्थानीय संग्रह में रखे जाते हैं। ऐप में सर्वर अपलोड या क्लाउड सिंक नहीं है।', 'Answers are stored in encrypted local storage. The app has no server upload or cloud sync.'), Icons.lock_outline),
    ]));
  }

  Widget resultCard(Map<String, dynamic> result) {
    final isPhq2 = result['test'] == 'PHQ-2';
    final score = result['score'] as int? ?? 0;
    final safety = result['safetyFlag'] == true;
    return Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(isPhq2 ? tr('आपका PHQ-2 परिणाम', 'Your PHQ-2 result') : tr('आपका PHQ-9 परिणाम', 'Your PHQ-9 result'), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(score.toString(), style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w800, color: KeRiMindCareApp.teal)),
        Text(isPhq2 ? ' / 6' : ' / 27', style: const TextStyle(color: const Color(0xFF526457))),
      ]),
      Text(isPhq2 ? phq2Band(score, hi) : band(score, hi), style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Text(isPhq2 ? phq2Guidance(score, hi) : guidance(score, hi)),
      if (safety) ...[
        const SizedBox(height: 12),
        info(tr('सुरक्षा सहायता जरूरी', 'Safety support is important'), tr('प्रश्न 9 पर दिया गया जवाब तत्काल मानवीय सहायता और पेशेवर मूल्यांकन की जरूरत का संकेत हो सकता है। Tele-MANAS 14416 या आपातकाल में 112 से संपर्क करें।', 'Your answer to item 9 deserves prompt human support and professional assessment. Contact Tele-MANAS 14416 or emergency services at 112 if in immediate danger.'), Icons.health_and_safety, warning: true),
      ],
      const SizedBox(height: 10),
      Text(tr('यह स्क्रीनिंग परिणाम है, चिकित्सकीय निदान नहीं।', 'This is a screening result, not a clinical diagnosis.'), style: const TextStyle(fontSize: 12, color: const Color(0xFF526457))),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => AssessmentReportPage(record: result, hindi: hi))),
        icon: const Icon(Icons.analytics_outlined),
        label: Text(tr('पूरा विश्लेषण देखें', 'View full analysis')),
      ),
    ])));
  }

  Widget learnPage() => RecoveryLearningPage(hindi: hi);

  Widget carePage() => page(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    heading(tr('MindCare सहायता केंद्र', 'MindCare support centre'), tr('छोटे कदम, भरोसेमंद जानकारी और मानवीय सहायता।', 'Small steps, reliable information, and human support.')),
    Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [Icon(Icons.call, color: KeRiMindCareApp.teal, size: 30), SizedBox(width: 10), Expanded(child: Text('Tele-MANAS', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)))]),
      const SizedBox(height: 8),
      Text(tr('भारत सरकार की राष्ट्रीय टेली मानसिक स्वास्थ्य सहायता सेवा। प्रशिक्षित काउंसलर से बात करने और जरूरत के अनुसार आगे की सेवाओं का मार्गदर्शन पाने के लिए कॉल करें।', 'Government of India’s national tele-mental health support service. Call to speak with a trained counsellor and receive guidance or referral to further services.')),
      const SizedBox(height: 14),
      const Text('14416', style: TextStyle(fontSize: 36, color: KeRiMindCareApp.teal, fontWeight: FontWeight.w900)),
      const Text('1800-89-14416  •  24×7  •  Toll-free'),
      const SizedBox(height: 8),
      Text(tr('कॉल करने के लिए मोबाइल नेटवर्क जरूरी है। यह ऐप कॉल अपने आप शुरू नहीं करता।', 'A mobile network is required. This app does not place calls automatically.'), style: const TextStyle(fontSize: 12, color: const Color(0xFF526457))),
    ]))),
    section(tr('घर पर किए जा सकने वाले सहायक अभ्यास', 'Supportive practices you can try at home'), [
      tr('धीमी और सहज साँस: आराम से बैठें और बिना जोर लगाए धीरे साँस लें। असहजता हो तो रोक दें।', 'Gentle breathing: Sit comfortably and breathe slowly without forcing it. Stop if uncomfortable.'),
      tr('5-4-3-2-1 Grounding: 5 चीजें देखें, 4 महसूस करें, 3 आवाजें सुनें, 2 गंध पहचानें और 1 स्वाद पर ध्यान दें।', '5-4-3-2-1 grounding: Notice 5 things you see, 4 you feel, 3 you hear, 2 you smell, and 1 you taste.'),
      tr('किसी भरोसेमंद व्यक्ति को छोटा संदेश भेजें।', 'Send a short message to someone you trust.'),
      tr('आज के लिए एक छोटा और संभव काम चुनें।', 'Choose one small, manageable task for today.'),
      tr('नींद, भोजन और हल्की गतिविधि की नियमितता बनाने की कोशिश करें।', 'Try to keep a gentle routine for sleep, meals, and light activity.'),
    ]),
    section(tr('आज के लिए एक दयालु संदेश', 'A kind thought for today'), [
      tr('आपको सब कुछ आज ही ठीक करने की जरूरत नहीं है। मदद माँगना भी आगे बढ़ने का एक कदम है।', 'You do not have to fix everything today. Asking for help is also a step forward.'),
      tr('आपकी परेशानी वास्तविक है और आप सम्मान व देखभाल के हकदार हैं।', 'Your struggle is real, and you deserve care and respect.'),
    ]),
    info(tr('तत्काल खतरे में?', 'In immediate danger?'), tr('अकेले न रहें। किसी भरोसेमंद व्यक्ति को तुरंत बताएं, नजदीकी अस्पताल जाएँ या भारत की आपातकालीन सेवा 112 पर संपर्क करें। Tele-MANAS 14416 भी उपलब्ध है।', 'Do not stay alone. Tell someone you trust, go to the nearest hospital, or contact India’s emergency service at 112. Tele-MANAS 14416 is also available.'), Icons.emergency, warning: true),
    sourceNote(),
  ]));

  Widget profilePage() => page(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    heading(tr('आपकी प्रोफाइल', 'Your profile'), tr('उम्र और वैकल्पिक जानकारी स्क्रीनिंग की उपयुक्तता समझने में मदद करती है।', 'Age and optional details help determine assessment eligibility.')),
    ProfileEditor(
      initialAge: (data['profile'] as Map)['age']?.toString() ?? '',
      initialGender: (data['profile'] as Map)['gender']?.toString() ?? 'prefer_not_to_say',
      hindi: hi,
      onSave: (newAge, gender) async {
        data['profile'] = {'age': newAge, 'gender': gender};
        await persist();
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('प्रोफाइल सुरक्षित की गई।', 'Profile saved locally.'))));
        }
      },
    ),
    const SizedBox(height: 18),
    Text(tr('आपकी पिछली स्क्रीनिंग', 'Your previous screenings'),
      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
    const SizedBox(height: 10),
    if ((data['history'] as List).isEmpty)
      Text(tr('अभी कोई रिपोर्ट सेव नहीं है।', 'No saved reports yet.'))
    else
      ...(data['history'] as List).take(8).map((item) {
        final record = Map<String, dynamic>.from(item as Map);
        final details = record['details'] as Map?;
        final summary = details == null
            ? record['score'].toString() + '/' + (record['maxScore']?.toString() ?? '27')
            : details.entries.map((entry) {
                final value = Map<String, dynamic>.from(entry.value as Map);
                return entry.key.toString().substring(0, 1) + ':' + value['score'].toString();
              }).join('  ');
        return Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.assessment_outlined)),
          title: Text(record['test'].toString() + ' • ' + summary),
          subtitle: Text(record['date'].toString().split('T').first + ' • ' + (record['band'] ?? '').toString()),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => AssessmentReportPage(record: record, hindi: hi))),
        ));
      }),
    OutlinedButton.icon(
      onPressed: () async {
        final confirm = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
          title: Text(tr('स्थानीय डेटा मिटाएँ?', 'Erase local data?')),
          content: Text(tr('इस डिवाइस पर सेव प्रोफाइल और स्क्रीनिंग हिस्ट्री स्थायी रूप से हट जाएगी।', 'The saved profile and screening history on this device will be permanently erased.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('रद्द करें', 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('मिटाएँ', 'Erase'))),
          ],
        ));
        if (confirm == true) {
          await vault.erase();
          data = {'profile': <String, dynamic>{}, 'history': <dynamic>[]};
          if (mounted) setState(() {});
        }
      },
      icon: const Icon(Icons.delete_outline),
      label: Text(tr('मेरी प्रोफाइल और हिस्ट्री मिटाएँ', 'Erase my profile and history')),
    ),
    const SizedBox(height: 10),
    info(tr('डेटा सुरक्षा', 'Data protection'), tr('प्रोफाइल और स्क्रीनिंग हिस्ट्री एन्क्रिप्ट करके इसी डिवाइस में रखी जाती है। ऐप में अकाउंट, क्लाउड सिंक या सर्वर अपलोड नहीं है। ब्राउजर डेटा मिटाने पर वेब संस्करण की स्थानीय जानकारी भी मिट सकती है।', 'Profile and screening history are encrypted and stored on this device. There is no account, cloud sync, or server upload. Clearing browser data may erase local information.'), Icons.lock),
  ]));

  Widget sourceNote() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(tr(
      'स्रोत: भारत सरकार का Tele-MANAS पोर्टल और स्वास्थ्य एवं परिवार कल्याण मंत्रालय। आधिकारिक वेबसाइट: telemanas.mohfw.gov.in',
      'Sources: Government of India Tele-MANAS portal and Ministry of Health and Family Welfare. Official website: telemanas.mohfw.gov.in',
    ), style: const TextStyle(fontSize: 11, color: const Color(0xFF526457))),
  );
}

class ProfileEditor extends StatefulWidget {
  const ProfileEditor({super.key, required this.initialAge, required this.initialGender, required this.hindi, required this.onSave});
  final String initialAge;
  final String initialGender;
  final bool hindi;
  final Future<void> Function(String age, String gender) onSave;
  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditor> {
  late final controller = TextEditingController(text: widget.initialAge);
  late String gender = widget.initialGender;

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final hi = widget.hindi;
    return Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(hi ? 'व्यक्तिगत जानकारी' : 'Personal details', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      const SizedBox(height: 14),
      TextField(controller: controller, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: hi ? 'उम्र (वर्ष)' : 'Age (years)', hintText: '3+')),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: gender,
        decoration: InputDecoration(labelText: hi ? 'Gender (वैकल्पिक)' : 'Gender (optional)'),
        items: [
          DropdownMenuItem(value: 'male', child: Text(hi ? 'पुरुष' : 'Male')),
          DropdownMenuItem(value: 'female', child: Text(hi ? 'महिला' : 'Female')),
          DropdownMenuItem(value: 'other', child: Text(hi ? 'अन्य' : 'Other')),
          DropdownMenuItem(value: 'prefer_not_to_say', child: Text(hi ? 'बताना नहीं चाहते' : 'Prefer not to say')),
        ],
        onChanged: (v) => setState(() => gender = v ?? 'prefer_not_to_say'),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () {
          final value = int.tryParse(controller.text.trim());
          if (value == null || value < 3 || value > 120) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(hi ? 'कृपया 3 से 120 के बीच सही उम्र दर्ज करें।' : 'Enter a valid age between 3 and 120.')));
            return;
          }
          widget.onSave(value.toString(), gender);
        },
        icon: const Icon(Icons.save_outlined),
        label: Text(hi ? 'प्रोफाइल सुरक्षित करें' : 'Save profile'),
      ),
      const SizedBox(height: 8),
      Text(hi
        ? 'Gender वैकल्पिक है। उम्र के अनुसार उपयुक्त स्क्रीनिंग विकल्प दिखाए जाते हैं; स्कोर में gender-based बदलाव नहीं किया जाता।'
        : 'Gender is optional. Age is used to show age-appropriate screening options; no gender-based score adjustment is applied.',
        style: const TextStyle(fontSize: 11, color: const Color(0xFF526457))),
    ])));
  }
}
