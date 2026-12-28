
import 'package:flutter/material.dart';

typedef AssessmentSaveCallback = Future<void> Function(Map<String, dynamic> result);

class AssessmentQuestion {
  const AssessmentQuestion(this.text);
  final String text;
}

class AssessmentSpec {
  const AssessmentSpec({
    required this.id, required this.title, required this.subtitle,
    required this.minAge, required this.maxAge, required this.questions,
    required this.options, required this.instruction, required this.source,
    required this.kind,
  });
  final String id, title, subtitle, instruction, source, kind;
  final int minAge, maxAge;
  final List<AssessmentQuestion> questions;
  final List<String> options;
  int get maxScore => questions.length * (kind == 'yesNo' ? 1 : kind == 'three' ? 2 : 3);

  Map<String, dynamic> score(List<int> answers, int age) {
    if (answers.length != questions.length) throw ArgumentError('Every question must have an answer.');
    if (id == 'DASS-21') {
      int sum(List<int> indexes) => indexes.fold<int>(0, (v, i) => v + answers[i]);
      final depression = sum(const [2, 4, 9, 12, 15, 16, 20]) * 2;
      final anxiety = sum(const [1, 3, 6, 8, 14, 18, 19]) * 2;
      final stress = sum(const [0, 5, 7, 10, 11, 13, 17]) * 2;
      return {
        'score': depression + anxiety + stress, 'maxScore': 126,
        'band': 'Three separate subscale results',
        'details': {
          'Depression': {'score': depression, 'max': 42, 'band': _dassBand(depression, 'depression')},
          'Anxiety': {'score': anxiety, 'max': 42, 'band': _dassBand(anxiety, 'anxiety')},
          'Stress': {'score': stress, 'max': 42, 'band': _dassBand(stress, 'stress')},
        },
        'guidance': 'Review each subscale separately with a qualified professional. DASS-21 is not a diagnostic test.',
      };
    }
    if (id == 'GDS-15' || id == 'GDS-30') {
      const gds30YesItems = <int>{2, 3, 4, 6, 8, 10, 11, 12, 13, 14, 16, 17, 18, 20, 22, 23, 24, 25, 26, 28};
      const gds15YesItems = <int>{2, 3, 4, 6, 8, 9, 10, 12, 14, 15};
      final yesItems = id == 'GDS-15' ? gds15YesItems : gds30YesItems;
      final score = answers.asMap().entries.fold<int>(0, (total, entry) {
        final yesResponse = entry.value == 0;
        return total + (yesResponse == yesItems.contains(entry.key + 1) ? 1 : 0);
      });
      final band = id == 'GDS-15'
          ? (score >= 5 ? 'Screen-positive range (follow-up suggested)' : 'Below screening threshold')
          : (score <= 9 ? 'Within lower symptom range' : score <= 19 ? 'Elevated symptom range' : 'Higher symptom range');
      return {'score': score, 'maxScore': questions.length, 'band': band,
        'guidance': 'A positive or elevated score needs a clinical conversation; it is not a diagnosis.'};
    }
    if (id == 'PSC-17') {
      final attention = const [0, 2, 6, 12, 16].fold<int>(0, (v, i) => v + answers[i]);
      final externalizing = const [3, 4, 7, 9, 11, 13, 15].fold<int>(0, (v, i) => v + answers[i]);
      final internalizing = const [1, 5, 8, 10, 14].fold<int>(0, (v, i) => v + answers[i]);
      final total = attention + externalizing + internalizing;
      return {
        'score': total, 'maxScore': 34,
        'band': total >= 15 || attention >= 7 || externalizing >= 7 || internalizing >= 5
            ? 'Follow-up evaluation suggested' : 'Below screening thresholds',
        'details': {
          'Attention': {'score': attention, 'max': 10, 'band': attention >= 7 ? 'At/above screening threshold' : 'Below threshold'},
          'Externalizing': {'score': externalizing, 'max': 14, 'band': externalizing >= 7 ? 'At/above screening threshold' : 'Below threshold'},
          'Internalizing': {'score': internalizing, 'max': 10, 'band': internalizing >= 5 ? 'At/above screening threshold' : 'Below threshold'},
        },
        'guidance': 'Parent/caregiver screening only. Discuss concerns with a pediatric or mental-health professional.',
      };
    }
    if (id == 'PSC-35') {
      final excludedForPreschool = age <= 5 ? const {4, 5, 16, 17} : const <int>{};
      final total = answers.asMap().entries.fold<int>(0, (v, e) =>
        v + (excludedForPreschool.contains(e.key) ? 0 : e.value));
      final cutoff = age <= 5 ? 24 : 28;
      final maximum = age <= 5 ? 62 : 70;
      return {'score': total, 'maxScore': maximum,
        'band': total >= cutoff ? 'Follow-up evaluation suggested' : 'Below screening threshold',
        'guidance': 'Parent/caregiver screening only. The age-specific cutoff is a screening aid, not a diagnosis.'};
    }
    if (id == 'PHQ-A') {
      final score = answers.fold<int>(0, (v, i) => v + i);
      final band = score <= 4 ? 'Minimal symptom range' : score <= 9 ? 'Mild symptom range' : score <= 14 ? 'Moderate symptom range' : score <= 19 ? 'Moderately severe symptom range' : 'Severe symptom range';
      return {'score': score, 'maxScore': 27, 'band': band, 'safetyFlag': answers[8] > 0,
        'guidance': 'This adolescent screening measure covers the past 7 days. A qualified clinician should review the result.'};
    }
    throw UnsupportedError('Scoring is not configured for ' + id);
  }

  static String _dassBand(int score, String scale) {
    final limits = scale == 'depression' ? const [9, 13, 20, 27] :
      scale == 'anxiety' ? const [7, 9, 14, 19] : const [14, 18, 25, 33];
    if (score <= limits[0]) return 'Normal';
    if (score <= limits[1]) return 'Mild';
    if (score <= limits[2]) return 'Moderate';
    if (score <= limits[3]) return 'Severe';
    return 'Extremely severe';
  }
}

const dass21 = AssessmentSpec(
  id: 'DASS-21', title: 'DASS-21', subtitle: 'Depression • Anxiety • Stress',
  minAge: 18, maxAge: 120, kind: 'four',
  instruction: 'Please read each statement and choose how much it applied to you over the past week.',
  source: 'Lovibond & Lovibond, Depression Anxiety Stress Scales. Official DASS FAQ states the questionnaire is public domain.',
  options: ['Did not apply to me at all', 'Applied to me to some degree / some of the time', 'Applied to me considerably / a good part of the time', 'Applied to me very much / most of the time'],
  questions: [
    AssessmentQuestion('I found it hard to wind down.'),
    AssessmentQuestion('I was aware of dryness of my mouth.'),
    AssessmentQuestion('I couldn’t seem to experience any positive feeling at all.'),
    AssessmentQuestion('I experienced breathing difficulty (e.g., excessively rapid breathing or breathlessness in the absence of physical exertion).'),
    AssessmentQuestion('I found it difficult to work up the initiative to do things.'),
    AssessmentQuestion('I tended to over-react to situations.'),
    AssessmentQuestion('I experienced trembling (e.g., in the hands).'),
    AssessmentQuestion('I felt that I was using a lot of nervous energy.'),
    AssessmentQuestion('I was worried about situations in which I might panic and make a fool of myself.'),
    AssessmentQuestion('I felt that I had nothing to look forward to.'),
    AssessmentQuestion('I found myself getting agitated.'),
    AssessmentQuestion('I found it difficult to relax.'),
    AssessmentQuestion('I felt down-hearted and blue.'),
    AssessmentQuestion('I was intolerant of anything that kept me from getting on with what I was doing.'),
    AssessmentQuestion('I felt I was close to panic.'),
    AssessmentQuestion('I was unable to become enthusiastic about anything.'),
    AssessmentQuestion('I felt I wasn’t worth much as a person.'),
    AssessmentQuestion('I felt that I was rather touchy.'),
    AssessmentQuestion('I was aware of the action of my heart in the absence of physical exertion (e.g., increased heart rate or a skipped beat).'),
    AssessmentQuestion('I felt scared without any good reason.'),
    AssessmentQuestion('I felt that life was meaningless.'),
  ],
);

const _gds30Questions = <AssessmentQuestion>[
  AssessmentQuestion('Are you basically satisfied with your life?'),
  AssessmentQuestion('Have you dropped many of your activities and interests?'),
  AssessmentQuestion('Do you feel that your life is empty?'),
  AssessmentQuestion('Do you often get bored?'),
  AssessmentQuestion('Are you hopeful about the future?'),
  AssessmentQuestion('Are you bothered by thoughts you can’t get out of your head?'),
  AssessmentQuestion('Are you in good spirits most of the time?'),
  AssessmentQuestion('Are you afraid that something bad is going to happen to you?'),
  AssessmentQuestion('Do you feel happy most of the time?'),
  AssessmentQuestion('Do you often feel helpless?'),
  AssessmentQuestion('Do you often get restless and fidgety?'),
  AssessmentQuestion('Do you prefer to stay at home, rather than going out and doing new things?'),
  AssessmentQuestion('Do you frequently worry about the future?'),
  AssessmentQuestion('Do you feel you have more problems with memory than most?'),
  AssessmentQuestion('Do you think it is wonderful to be alive now?'),
  AssessmentQuestion('Do you often feel downhearted and blue?'),
  AssessmentQuestion('Do you feel pretty worthless the way you are now?'),
  AssessmentQuestion('Do you worry a lot about the past?'),
  AssessmentQuestion('Do you find life very exciting?'),
  AssessmentQuestion('Is it hard for you to get started on new projects?'),
  AssessmentQuestion('Do you feel full of energy?'),
  AssessmentQuestion('Do you feel that your situation is hopeless?'),
  AssessmentQuestion('Do you think that most people are better off than you are?'),
  AssessmentQuestion('Do you frequently get upset over little things?'),
  AssessmentQuestion('Do you frequently feel like crying?'),
  AssessmentQuestion('Do you have trouble concentrating?'),
  AssessmentQuestion('Do you enjoy getting up in the morning?'),
  AssessmentQuestion('Do you prefer to avoid social gatherings?'),
  AssessmentQuestion('Is it easy for you to make decisions?'),
  AssessmentQuestion('Is your mind as clear as it used to be?'),
];

const _gds15Questions = <AssessmentQuestion>[
  AssessmentQuestion('Are you basically satisfied with your life?'),
  AssessmentQuestion('Have you dropped many of your activities and interests?'),
  AssessmentQuestion('Do you feel that your life is empty?'),
  AssessmentQuestion('Do you often get bored?'),
  AssessmentQuestion('Are you in good spirits most of the time?'),
  AssessmentQuestion('Are you afraid that something bad is going to happen to you?'),
  AssessmentQuestion('Do you feel happy most of the time?'),
  AssessmentQuestion('Do you often feel helpless?'),
  AssessmentQuestion('Do you prefer to stay at home, rather than going out and doing new things?'),
  AssessmentQuestion('Do you feel you have more problems with memory than most?'),
  AssessmentQuestion('Do you think it is wonderful to be alive now?'),
  AssessmentQuestion('Do you feel pretty worthless the way you are now?'),
  AssessmentQuestion('Do you feel full of energy?'),
  AssessmentQuestion('Do you feel that your situation is hopeless?'),
  AssessmentQuestion('Do you think that most people are better off than you are?'),
];

const gds30 = AssessmentSpec(
  id: 'GDS-30', title: 'GDS-30', subtitle: 'Geriatric Depression Scale • Long form',
  minAge: 60, maxAge: 120, kind: 'yesNo',
  instruction: 'Choose the answer that best describes how you have felt over the past week.',
  source: 'Yesavage et al. GDS original scale is public domain; Stanford University official form.',
  options: ['Yes', 'No'], questions: _gds30Questions,
);
final gds15 = AssessmentSpec(
  id: 'GDS-15', title: 'GDS-15', subtitle: 'Geriatric Depression Scale • Short form',
  minAge: 60, maxAge: 120, kind: 'yesNo',
  instruction: 'Choose the answer that best describes how you have felt over the past week.',
  source: 'Sheikh & Yesavage short form; Stanford University official form.',
  options: ['Yes', 'No'], questions: _gds15Questions,
);

const phqA = AssessmentSpec(
  id: 'PHQ-A', title: 'PHQ-A', subtitle: 'Adolescent depression screening',
  minAge: 11, maxAge: 17, kind: 'four',
  instruction: 'During the past 7 days, how often have you been bothered by each of the following symptoms?',
  source: 'APA Severity Measure for Depression—Child Age 11–17, adapted from PHQ-A; public-domain measure.',
  options: ['Not at all', 'Several days', 'More than half the days', 'Nearly every day'],
  questions: [
    AssessmentQuestion('Feeling down, depressed, irritable, or hopeless?'),
    AssessmentQuestion('Little interest or pleasure in doing things?'),
    AssessmentQuestion('Trouble falling asleep, staying asleep, or sleeping too much?'),
    AssessmentQuestion('Poor appetite, weight loss, or overeating?'),
    AssessmentQuestion('Feeling tired, or having little energy?'),
    AssessmentQuestion('Feeling bad about yourself—or feeling that you are a failure, or that you have let yourself or your family down?'),
    AssessmentQuestion('Trouble concentrating on things like school work, reading, or watching TV?'),
    AssessmentQuestion('Moving or speaking so slowly that other people could have noticed? Or the opposite—being so fidgety or restless that you were moving around a lot more than usual?'),
    AssessmentQuestion('Thoughts that you would be better off dead, or of hurting yourself in some way?'),
  ],
);

const _psc17Questions = <AssessmentQuestion>[
  AssessmentQuestion('Fidgety, unable to sit still'),
  AssessmentQuestion('Feels sad, unhappy'),
  AssessmentQuestion('Daydreams too much'),
  AssessmentQuestion('Refuses to share'),
  AssessmentQuestion('Does not understand other people’s feelings'),
  AssessmentQuestion('Feels hopeless'),
  AssessmentQuestion('Has trouble concentrating'),
  AssessmentQuestion('Fights with other children'),
  AssessmentQuestion('Is down on him or herself'),
  AssessmentQuestion('Blames others for his or her troubles'),
  AssessmentQuestion('Seems to be having less fun'),
  AssessmentQuestion('Does not listen to rules'),
  AssessmentQuestion('Acts as if driven by a motor'),
  AssessmentQuestion('Teases others'),
  AssessmentQuestion('Worries a lot'),
  AssessmentQuestion('Takes things that do not belong to him or her'),
  AssessmentQuestion('Distracted easily'),
];
const psc17 = AssessmentSpec(
  id: 'PSC-17', title: 'PSC-17', subtitle: 'Pediatric Symptom Checklist • Parent/caregiver',
  minAge: 4, maxAge: 17, kind: 'three',
  instruction: 'Please indicate how often each statement describes the child.',
  source: 'Jellinek, Murphy, Gardner & Kelleher; PSC-17 form and scoring guidance.',
  options: ['Never', 'Sometimes', 'Often'], questions: _psc17Questions,
);
const psc35 = AssessmentSpec(
  id: 'PSC-35', title: 'PSC-35', subtitle: 'Pediatric Symptom Checklist • Parent/caregiver',
  minAge: 4, maxAge: 16, kind: 'three',
  instruction: 'Please mark the answer that best describes the child.',
  source: 'Jellinek et al. Pediatric Symptom Checklist; public-use form with citation.',
  options: ['Never', 'Sometimes', 'Often'],
  questions: [
    AssessmentQuestion('Complains of aches and pains'),
    AssessmentQuestion('Spends more time alone'),
    AssessmentQuestion('Tires easily, has little energy'),
    AssessmentQuestion('Fidgety, unable to sit still'),
    AssessmentQuestion('Has trouble with a teacher'),
    AssessmentQuestion('Less interested in school'),
    AssessmentQuestion('Acts as if driven by a motor'),
    AssessmentQuestion('Daydreams too much'),
    AssessmentQuestion('Distracted easily'),
    AssessmentQuestion('Is afraid of new situations'),
    AssessmentQuestion('Feels sad, unhappy'),
    AssessmentQuestion('Is irritable, angry'),
    AssessmentQuestion('Feels hopeless'),
    AssessmentQuestion('Has trouble concentrating'),
    AssessmentQuestion('Less interested in friends'),
    AssessmentQuestion('Fights with other children'),
    AssessmentQuestion('Absent from school'),
    AssessmentQuestion('School grades dropping'),
    AssessmentQuestion('Is down on him or herself'),
    AssessmentQuestion('Visits the doctor with doctor finding nothing wrong'),
    AssessmentQuestion('Has trouble sleeping'),
    AssessmentQuestion('Worries a lot'),
    AssessmentQuestion('Wants to be with you more than before'),
    AssessmentQuestion('Feels he or she is bad'),
    AssessmentQuestion('Takes unnecessary risks'),
    AssessmentQuestion('Gets hurt frequently'),
    AssessmentQuestion('Seems to be having less fun'),
    AssessmentQuestion('Acts younger than children his or her age'),
    AssessmentQuestion('Does not listen to rules'),
    AssessmentQuestion('Does not show feelings'),
    AssessmentQuestion('Does not understand other people’s feelings'),
    AssessmentQuestion('Teases others'),
    AssessmentQuestion('Blames others for his or her troubles'),
    AssessmentQuestion('Takes things that do not belong to him or her'),
    AssessmentQuestion('Refuses to share'),
  ],
);

class AssessmentSuitePage extends StatefulWidget {
  const AssessmentSuitePage({super.key, required this.age, required this.hindi,
    required this.onStartPhq9, required this.onCompleted});
  final int? age;
  final bool hindi;
  final ValueChanged<int> onStartPhq9;
  final AssessmentSaveCallback onCompleted;
  @override
  State<AssessmentSuitePage> createState() => _AssessmentSuitePageState();
}

class _AssessmentSuitePageState extends State<AssessmentSuitePage> {
  AssessmentSpec? selected;
  List<int?> answers = [];
  int questionIndex = 0;
  Map<String, dynamic>? result;
  bool saving = false;
  bool saveFailed = false;
  int? assessmentAge;
  @override
  void initState() { super.initState(); assessmentAge = widget.age; }
  @override
  void didUpdateWidget(covariant AssessmentSuitePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.age != widget.age) assessmentAge = widget.age;
  }
  String tr(String hi, String en) => widget.hindi ? hi : en;
  bool eligible(AssessmentSpec spec) => assessmentAge != null && assessmentAge! >= spec.minAge && assessmentAge! <= spec.maxAge;

  void begin(AssessmentSpec spec) => setState(() {
    selected = spec; answers = List<int?>.filled(spec.questions.length, null);
    questionIndex = 0; result = null;
  });

  Future<void> finish() async {
    final spec = selected!;
    final values = answers.cast<int>();
    final scored = spec.score(values, assessmentAge!);
    final record = <String, dynamic>{'test': spec.id, ...scored,
      'date': DateTime.now().toIso8601String(), 'age': assessmentAge, 'answers': values,
      'respondent': spec.id.startsWith('PSC') ? 'parent/caregiver' : 'self'};
    setState(() { result = record; saving = true; saveFailed = false; });
    try {
      await widget.onCompleted(record);
      if (mounted) setState(() => saving = false);
    } catch (_) {
      // The user must still see the calculated result if local history saving fails.
      if (mounted) setState(() { saving = false; saveFailed = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (selected != null) return _runner();
    return SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 920),
      child: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 22), children: [
        Text(tr('मानसिक स्वास्थ्य आकलन', 'Mental health assessments'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(tr('उम्र के अनुसार उपयुक्त प्रश्नावली चुनें। सभी परिणाम शुरुआती स्क्रीनिंग हैं, निदान नहीं।',
          'Choose an age-appropriate questionnaire. All results are preliminary screens, not diagnoses.'),
          style: const TextStyle(color: Colors.blueGrey)),
        const SizedBox(height: 16),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('किसका आकलन करना है?', 'Who is being assessed?'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 5),
            Text(tr('यह उम्र प्रोफाइल की उम्र से अलग चुनी जा सकती है।', 'This age can be different from the profile owner’s age.'),
              style: const TextStyle(color: Colors.blueGrey, fontSize: 12)),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              value: assessmentAge, isExpanded: true,
              decoration: InputDecoration(labelText: tr('आकलन करवाने वाले की उम्र (वर्ष)', 'Age of person being assessed (years)'), border: const OutlineInputBorder()),
              hint: Text(tr('उम्र चुनें', 'Select age')),
              items: List.generate(118, (i) => i + 3).map((v) => DropdownMenuItem<int>(value: v, child: Text(v.toString() + ' ' + tr('वर्ष', 'years')))).toList(),
              onChanged: (v) => setState(() { assessmentAge = v; selected = null; result = null; }),
            ),
          ],
        ))),
        const SizedBox(height: 12),
        if (assessmentAge == null) _notice(tr('पहले आकलन करवाने वाले व्यक्ति की उम्र चुनें।', 'Select the age of the person being assessed first.')),
        
        _sectionTitle(tr('वयस्क • 18+', 'Adults • 18+')),
        _card('PHQ-9', tr('डिप्रेशन लक्षण • पिछले 2 सप्ताह', 'Depression symptoms • Past 2 weeks'),
          tr('उपलब्ध', 'Available'), assessmentAge != null && assessmentAge! >= 18, assessmentAge != null && assessmentAge! >= 18 ? () => widget.onStartPhq9(assessmentAge!) : null),
        _assessmentCard(dass21),
        _card('BDI-II', tr('21 प्रश्न • Pearson का लाइसेंस प्राप्त आकलन', '21 items • Pearson-licensed assessment'),
          tr('लाइसेंस जरूरी', 'License required'), false, null),
        const SizedBox(height: 12),
        _sectionTitle(tr('बुजुर्ग • 60+', 'Older adults • 60+')),
        _assessmentCard(gds15), _assessmentCard(gds30),
        const SizedBox(height: 12),
        _sectionTitle(tr('बच्चे • 3–12', 'Children • 3–12')),
        _card('PPSC / SWYC', tr('18–65 महीने • अभिभावक द्वारा', '18–65 months • Parent report'),
          tr('डिजिटल अनुमति बाकी', 'Digital-use approval pending'), false, null),
        _assessmentCard(psc35), _assessmentCard(psc17),
        const SizedBox(height: 12),
        _sectionTitle(tr('किशोर • 13–17', 'Adolescents • 13–17')),
        _assessmentCard(phqA), _assessmentCard(psc17),
        _card('SDQ', tr('भावनात्मक, व्यवहार और सामाजिक कठिनाइयाँ', 'Emotional, behavioural and social difficulties'),
          tr('डिजिटल लाइसेंस बाकी', 'Digital license pending'), false, null),
        _card('SCARED', tr('बच्चों और किशोरों में चिंता स्क्रीनिंग', 'Anxiety screening for children and adolescents'),
          tr('संस्करण सत्यापन बाकी', 'Version verification pending'), false, null),
        const SizedBox(height: 14),
        _notice(tr('3 वर्ष के बच्चों के लिए PPSC उपयुक्त आयु-सीमा में आता है, लेकिन SWYC के डेवलपर से इलेक्ट्रॉनिक प्रशासन की अनुमति मिलने तक इसे सक्रिय नहीं किया गया है। PSC-35/17 चार वर्ष से शुरू होते हैं।',
          'PPSC covers the preschool age range including age 3, but remains disabled until electronic-administration approval is obtained from the SWYC developers. PSC-35/17 start at age 4.')),
        _notice(tr('BDI-II और SDQ के प्रश्न कॉपी नहीं किए गए हैं। इनके डिजिटल उपयोग की लिखित अनुमति आवश्यक है।',
          'BDI-II and SDQ items are not copied into the app; written permission is required for digital use.')),
        const SizedBox(height: 8),
        Text(tr('प्रश्नावली के मूल प्रश्न अभी आधिकारिक अंग्रेज़ी शब्दों में दिखाए जाते हैं। हिंदी इंटरफेस उपलब्ध है; अनधिकृत अनुवाद से मानकीकरण प्रभावित हो सकता है।',
          'Instrument items are currently shown in their official English wording. The surrounding interface is bilingual; unauthorized translations could affect standardization.'),
          style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
      ]),
    )));
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
  );
  Widget _notice(String text) => Container(
    margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFFEAF4F1), borderRadius: BorderRadius.circular(14)),
    child: Text(text, style: const TextStyle(height: 1.4)),
  );
  Widget _card(String title, String subtitle, String tag, bool enabled, VoidCallback? action) =>
    Padding(padding: const EdgeInsets.only(bottom: 9), child: Card(child: ListTile(
      leading: CircleAvatar(
        backgroundColor: enabled ? const Color(0x1A168C83) : Colors.blueGrey.withValues(alpha: .10),
        child: Icon(enabled ? Icons.fact_check_outlined : Icons.lock_outline,
          color: enabled ? const Color(0xFF168C83) : Colors.blueGrey)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
      trailing: Text(tag, style: const TextStyle(fontSize: 10, color: Colors.blueGrey, fontWeight: FontWeight.bold)),
      onTap: action,
    )));
  Widget _assessmentCard(AssessmentSpec spec) {
    final ok = eligible(spec);
    return _card(spec.title, spec.subtitle + ' • ' + spec.questions.length.toString() + ' ' + tr('प्रश्न', 'items'),
      assessmentAge == null ? tr('उम्र चुनें', 'Select age') : ok ? tr('उपलब्ध', 'Available') : tr('आयु के लिए नहीं', 'Not age-eligible'),
      ok, ok ? () => begin(spec) : null);
  }

  Widget _runner() {
    final spec = selected!;
    if (result != null) return _resultPage(spec, result!);
    final q = spec.questions[questionIndex];
    final progress = (questionIndex + 1) / spec.questions.length;
    return SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 820),
      child: ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 24), children: [
        Row(children: [
          IconButton(onPressed: () => setState(() { selected = null; result = null; }), icon: const Icon(Icons.close)),
          Expanded(child: Text(spec.title + ' • ' + tr('प्रश्न', 'Question') + ' ' + (questionIndex + 1).toString() + '/' + spec.questions.length.toString(),
            style: const TextStyle(fontWeight: FontWeight.bold))),
          Text(((progress * 100).round()).toString() + '%'),
        ]),
        ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: progress, minHeight: 7)),
        const SizedBox(height: 20),
        Text(spec.instruction, style: const TextStyle(color: Colors.blueGrey, height: 1.4)),
        const SizedBox(height: 16),
        Card(child: Padding(padding: const EdgeInsets.all(22),
          child: Text(q.text, style: const TextStyle(fontSize: 20, height: 1.4, fontWeight: FontWeight.w700)))),
        const SizedBox(height: 12),
        ...List.generate(spec.options.length, (i) => Card(child: RadioListTile<int>(
          value: i, groupValue: answers[questionIndex],
          onChanged: (v) => setState(() => answers[questionIndex] = v),
          title: Text(spec.options[i]),
        ))),
        const SizedBox(height: 16),
        Row(children: [
          OutlinedButton.icon(onPressed: questionIndex == 0 ? null : () => setState(() => questionIndex--),
            icon: const Icon(Icons.arrow_back), label: Text(tr('पिछला', 'Back'))),
          const Spacer(),
          FilledButton.icon(
            onPressed: answers[questionIndex] == null || saving ? null : () {
              if (questionIndex < spec.questions.length - 1) { setState(() => questionIndex++); } else { finish(); }
            },
            icon: Icon(questionIndex == spec.questions.length - 1 ? Icons.check : Icons.arrow_forward),
            label: Text(saving ? tr('सहेज रहे हैं…', 'Saving…') :
              questionIndex == spec.questions.length - 1 ? tr('परिणाम देखें', 'See result') : tr('अगला', 'Next')),
          ),
        ]),
        const SizedBox(height: 12),
        _notice(tr('यह प्रश्नावली निदान नहीं करती। यदि आप परेशान हैं, तो किसी योग्य पेशेवर से बात करें।',
          'This questionnaire does not provide a diagnosis. If you are distressed, speak with a qualified professional.')),
      ]),
    )));
  }

  String _analysis(AssessmentSpec spec, Map<String, dynamic> data) {
    final band = (data['band'] ?? '').toString().toLowerCase();
    final score = data['score'] as int? ?? 0;
    final safety = data['safetyFlag'] == true;
    if (safety) return tr(
      'आपके जवाब में सुरक्षा से जुड़ा संकेत मिला है। इसे गंभीरता से लें और अभी किसी भरोसेमंद व्यक्ति को बताकर योग्य मानसिक-स्वास्थ्य विशेषज्ञ से जल्द संपर्क करें।',
      'Your answers include a safety concern. Please take it seriously, tell someone you trust now, and contact a qualified mental-health professional promptly.');
    if (spec.id == 'DASS-21') return tr(
      'DASS-21 में अवसाद, चिंता और तनाव के तीन अलग-अलग स्कोर देखें। जिस क्षेत्र का स्तर अधिक है, उसी पर पेशेवर के साथ बातचीत करना उपयोगी होगा।',
      'DASS-21 has three separate scores: depression, anxiety and stress. Focus on the areas with higher levels when discussing the result with a professional.');
    if (band.contains('minimal') || band.contains('below screening') || band.contains('normal') || band.contains('lower symptom') || band.contains('below threshold')) {
      return tr(
        'इस स्क्रीनिंग में अभी कम लक्षण/सीमा से नीचे का संकेत मिला है। अपनी दिनचर्या, नींद, गतिविधि और भरोसेमंद लोगों से बातचीत जारी रखें। परेशानी बनी रहे तो मदद लेना बिल्कुल ठीक है।',
        'This screening currently indicates a lower symptom level or a score below the screening threshold. Keep up supportive routines, sleep, activity and connection with trusted people. It is always okay to seek help if concerns persist.');
    }
    if (band.contains('mild')) return tr(
      'कुछ हल्के लक्षण दिखाई दे रहे हैं। नियमित नींद, हल्की शारीरिक गतिविधि, रोजमर्रा का छोटा लक्ष्य और किसी भरोसेमंद व्यक्ति से बात करना मददगार हो सकता है। लक्षण बने रहें या बढ़ें तो विशेषज्ञ से सलाह लें।',
      'Some mild symptoms are indicated. Regular sleep, gentle activity, a small daily goal and talking with someone you trust may help. Seek professional advice if symptoms persist or worsen.');
    return tr(
      'स्क्रीनिंग में आगे मूल्यांकन की जरूरत का संकेत मिला है। यह निदान नहीं है और इसका अर्थ यह नहीं कि सुधार संभव नहीं है। योग्य डॉक्टर/मानसिक-स्वास्थ्य विशेषज्ञ से परिणाम साझा करें और सहायता लेने में देर न करें।',
      'The screening suggests that further evaluation may be helpful. This is not a diagnosis, and it does not mean improvement is out of reach. Share the result with a qualified clinician or mental-health professional and seek support.');
  }

  Widget _resultPage(AssessmentSpec spec, Map<String, dynamic> data) {
    final score = data['score'] as int? ?? 0;
    final max = data['maxScore'] as int? ?? spec.maxScore;
    final details = data['details'] as Map?;
    final safety = data['safetyFlag'] == true;
    return SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 820),
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Icon(Icons.check_circle_outline, size: 52, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 12),
        Text(spec.title + ' • ' + tr('परिणाम', 'Result'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (spec.id != 'DASS-21') Text(score.toString() + ' / ' + max.toString(),
          style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900)),
        Text((data['band'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        if (details != null) ...details.entries.map((entry) {
          final value = Map<String, dynamic>.from(entry.value as Map);
          return Card(child: ListTile(title: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(value['score'].toString() + ' / ' + value['max'].toString() + ' • ' + value['band'].toString())));
        }),
        const SizedBox(height: 12),
        _notice(_analysis(spec, data)),
        const SizedBox(height: 10),
        Card(color: Theme.of(context).colorScheme.secondaryContainer,
          child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('एक सकारात्मक बात', 'A positive note'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 6),
              Text(tr(
                'यह स्कोर आपकी पहचान या पूरी कहानी नहीं है। आपने अपने मन की स्थिति समझने के लिए एक अच्छा कदम उठाया है। छोटे, नियमित कदम और सही सहयोग से बेहतर महसूस करने की दिशा में आगे बढ़ा जा सकता है।',
                'This score is not your identity or your whole story. You have taken a constructive step by checking in with yourself. Small, steady steps and the right support can help you move toward feeling better.')),
            ],
          ))),
        if (saveFailed) _notice(tr(
          'परिणाम स्क्रीन पर उपलब्ध है, लेकिन इतिहास में सुरक्षित नहीं हो पाया। इसे अभी नोट कर लें।',
          'Your result is visible, but it could not be saved to history. Please note it down for now.')),
        if (saving) Text(tr('परिणाम सुरक्षित किया जा रहा है…', 'Saving result…'),
          style: const TextStyle(color: Colors.blueGrey)),
        if (safety) Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFFFF0E8), borderRadius: BorderRadius.circular(16)),
          child: Text(tr(
            'आपने खुद को नुकसान पहुँचाने या मर जाने से जुड़े विचारों की सूचना दी है। अभी किसी भरोसेमंद वयस्क/व्यक्ति को बताएं और योग्य पेशेवर से जल्द बात करें। तत्काल खतरे में अकेले न रहें; 112 या नजदीकी अस्पताल से मदद लें। Tele-MANAS: 14416।',
            'You indicated thoughts of self-harm or being better off dead. Tell a trusted adult/person now and seek prompt professional support. If in immediate danger, do not stay alone; call 112 or go to the nearest hospital. Tele-MANAS: 14416.',
          )),
        ),
        const SizedBox(height: 10),
        Text(tr('स्रोत', 'Source') + ': ' + spec.source, style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
        const SizedBox(height: 18),
        FilledButton.icon(onPressed: () => setState(() { selected = null; result = null; }),
          icon: const Icon(Icons.list_alt), label: Text(tr('अन्य आकलन चुनें', 'Choose another assessment'))),
      ]),
    )));
  }
}


class AssessmentReportPage extends StatelessWidget {
  const AssessmentReportPage({super.key, required this.record, required this.hindi});
  final Map<String, dynamic> record;
  final bool hindi;
  String tr(String h, String e) => hindi ? h : e;

  AssessmentSpec? get spec {
    final id = record['test']?.toString();
    for (final s in <AssessmentSpec>[dass21, gds15, gds30, phqA, psc17, psc35]) {
      if (s.id == id) return s;
    }
    return null;
  }

  String ranges(String id) {
    if (id == 'PHQ-9' || id == 'PHQ-A') return tr(
      '0–4 न्यूनतम • 5–9 हल्का • 10–14 मध्यम • 15–19 मध्यम से गंभीर • 20–27 गंभीर',
      '0–4 Minimal • 5–9 Mild • 10–14 Moderate • 15–19 Moderately severe • 20–27 Severe');
    if (id == 'GDS-15') return tr('0–4 कम • 5–8 हल्का • 9–11 मध्यम • 12–15 अधिक संकेत',
      '0–4 Lower • 5–8 Mild • 9–11 Moderate • 12–15 Higher indication');
    if (id == 'GDS-30') return tr('0–9 कम • 10–19 बढ़े हुए • 20–30 अधिक लक्षण',
      '0–9 Lower • 10–19 Elevated • 20–30 Higher symptoms');
    if (id == 'PSC-17') return tr('कुल 15+, Attention 7+, Externalizing 7+ या Internalizing 5+ पर आगे मूल्यांकन सुझाया जाता है।',
      'Follow-up is suggested at total 15+, Attention 7+, Externalizing 7+ or Internalizing 5+.');
    if (id == 'PSC-35') return tr('आयु 4–5: सीमा 24/62 • आयु 6+: सीमा 28/70।',
      'Ages 4–5: cutoff 24/62 • Ages 6+: cutoff 28/70.');
    if (id == 'DASS-21') return tr(
      'अवसाद: 0–9 सामान्य, 10–13 हल्का, 14–20 मध्यम, 21–27 गंभीर, 28+ अत्यधिक गंभीर। चिंता: 0–7 सामान्य, 8–9 हल्का, 10–14 मध्यम, 15–19 गंभीर, 20+ अत्यधिक गंभीर। तनाव: 0–14 सामान्य, 15–18 हल्का, 19–25 मध्यम, 26–33 गंभीर, 34+ अत्यधिक गंभीर।',
      'Depression: 0–9 Normal, 10–13 Mild, 14–20 Moderate, 21–27 Severe, 28+ Extremely severe. Anxiety: 0–7 Normal, 8–9 Mild, 10–14 Moderate, 15–19 Severe, 20+ Extremely severe. Stress: 0–14 Normal, 15–18 Mild, 19–25 Moderate, 26–33 Severe, 34+ Extremely severe.');
    return tr('यह स्कोर केवल शुरुआती स्क्रीनिंग संकेत है।', 'This score is a preliminary screening indicator only.');
  }

  String advice(String id, String band, bool safety) {
    if (safety) return tr(
      'सुरक्षा सबसे पहले: अभी अकेले न रहें। किसी भरोसेमंद व्यक्ति को बताएं और आज ही योग्य मानसिक-स्वास्थ्य विशेषज्ञ/डॉक्टर से संपर्क करें। तत्काल खतरे में 112 या नजदीकी अस्पताल जाएँ। Tele-MANAS 14416 पर 24×7 सहायता उपलब्ध है।',
      'Safety first: do not stay alone. Tell someone you trust and contact a qualified mental-health professional or doctor today. If in immediate danger, call 112 or go to a nearby hospital. Tele-MANAS 14416 is available 24×7.');
    final b = band.toLowerCase();
    if (id == 'DASS-21') return tr(
      'अवसाद, चिंता और तनाव के तीनों स्कोर अलग-अलग देखें। अधिक स्कोर वाले क्षेत्र पर क्लिनिकल साइकोलॉजिस्ट/मनोचिकित्सक से चर्चा करें। नियमित नींद, हल्की सैर, धीमी साँस और तनाव के कारण लिखना सहायक हो सकता है।',
      'Review depression, anxiety and stress separately. Discuss higher-scoring areas with a clinical psychologist or psychiatrist. Regular sleep, gentle walks, slow breathing and noting stressors may help.');
    if (b.contains('minimal') || b.contains('below') || b.contains('normal') || b.contains('lower') || b.contains('न्यूनतम')) return tr(
      'इस स्क्रीनिंग में कम लक्षण/सीमा से नीचे का संकेत है। नियमित नींद, संतुलित भोजन, शारीरिक गतिविधि, सामाजिक जुड़ाव और पसंदीदा काम जारी रखें। परेशानी बनी रहे तो सहायता लें।',
      'This screening indicates a lower symptom level or a score below threshold. Maintain regular sleep, balanced meals, physical activity, social connection and enjoyable activities. Seek help if concerns persist.');
    if (b.contains('mild') || b.contains('हल्का')) return tr(
      'अगले 2 सप्ताह छोटे कदम आजमाएँ: नियमित सोने-जागने का समय, रोज 20–30 मिनट हल्की गतिविधि, दिन के 1–2 छोटे लक्ष्य और भरोसेमंद व्यक्ति से खुलकर बात। शराब/नशे से बचें। लक्षण बने रहें, बढ़ें या कामकाज प्रभावित करें तो डॉक्टर/क्लिनिकल साइकोलॉजिस्ट से मिलें।',
      'For 2 weeks try small steps: regular sleep/wake times, 20–30 minutes of gentle activity daily, 1–2 small goals, and an honest conversation with someone you trust. Avoid alcohol/drugs. If symptoms persist, worsen or affect daily life, see a doctor or clinical psychologist.');
    if (b.contains('moderate') || b.contains('मध्यम')) return tr(
      'केवल Self-help पर निर्भर न रहें। आने वाले दिनों में क्लिनिकल साइकोलॉजिस्ट, मनोचिकित्सक या डॉक्टर से अपॉइंटमेंट लें। दिनचर्या सरल रखें, काम छोटे हिस्सों में बाँटें और भरोसेमंद व्यक्ति को बताएँ।',
      'Do not rely on self-help alone. Arrange an appointment in the coming days with a clinical psychologist, psychiatrist or doctor. Keep routines simple, break tasks into small steps and tell someone you trust.');
    return tr(
      'जल्द पेशेवर मूल्यांकन जरूरी है। डॉक्टर, मनोचिकित्सक या क्लिनिकल साइकोलॉजिस्ट से शीघ्र संपर्क करें। किसी भरोसेमंद व्यक्ति को साथ रखें। दवा स्वयं शुरू या बंद न करें। सुरक्षा संबंधी विचार हों तो तुरंत सहायता लें।',
      'Prompt professional assessment is important. Contact a doctor, psychiatrist or clinical psychologist soon and ask someone you trust to accompany you. Do not start or stop medication on your own. Seek immediate help for safety concerns.');
  }

  @override
  Widget build(BuildContext context) {
    final id = record['test']?.toString() ?? 'Assessment';
    final score = record['score'] as int? ?? 0;
    final max = record['maxScore'] as int? ?? (id == 'PHQ-9' ? 27 : 0);
    final band = (record['band'] ?? '').toString();
    final safety = record['safetyFlag'] == true;
    final details = record['details'] as Map?;
    final answers = (record['answers'] as List?)?.map((e) => (e as num).toInt()).toList() ?? <int>[];
    final selectedSpec = spec;
    final qTexts = selectedSpec?.questions.map((q) => q.text).toList() ?? <String>[];
    final phq9 = <String>[
      'Little interest or pleasure in doing things','Feeling down, depressed, or hopeless',
      'Trouble falling or staying asleep, or sleeping too much','Feeling tired or having little energy',
      'Poor appetite or overeating','Feeling bad about yourself or that you are a failure',
      'Trouble concentrating on things','Moving/speaking slowly or being unusually restless',
      'Thoughts of being better off dead or of hurting yourself',
    ];
    final options = id == 'PHQ-9'
      ? (hindi ? ['बिल्कुल नहीं','कई दिन','आधे से अधिक दिन','लगभग हर दिन'] : ['Not at all','Several days','More than half the days','Nearly every day'])
      : (selectedSpec?.options ?? <String>[]);
    final questions = id == 'PHQ-9' ? phq9 : qTexts;
    return Scaffold(
      appBar: AppBar(title: Text(tr('आकलन रिपोर्ट','Assessment report'))),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(id, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          Text(tr('आकलन की आयु: ','Age assessed: ') + (record['age']?.toString() ?? '—')),
          Text(tr('तिथि: ','Date: ') + (record['date'] ?? '').toString().split('T').first),
          if (details == null) Text(score.toString() + ' / ' + max.toString(), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
          Text(band, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        ]))),
        if (details != null) ...details.entries.map((entry) {
          final v = Map<String, dynamic>.from(entry.value as Map);
          return Card(child: ListTile(title: Text(entry.key.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(v['score'].toString() + ' / ' + v['max'].toString() + ' • ' + v['band'].toString())));
        }),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('स्कोर की श्रेणियाँ','Score ranges'), style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 7), Text(ranges(id), style: const TextStyle(height: 1.45)),
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('इस परिणाम का अर्थ और आगे क्या करें','Interpretation and what to do next'), style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 7), Text((record['guidance'] ?? '').toString(), style: const TextStyle(height: 1.45)),
          const SizedBox(height: 10), Text(advice(id, band, safety), style: const TextStyle(height: 1.45)),
        ]))),
        if (safety) Card(color: const Color(0xFFFFF0E8), child: Padding(padding: const EdgeInsets.all(16), child: Text(
          tr('प्रश्न 9 का उत्तर सुरक्षा से जुड़ा संकेत है। अभी किसी भरोसेमंद व्यक्ति को बताएं। तत्काल खतरे में 112 या नजदीकी अस्पताल से मदद लें। Tele-MANAS: 14416।',
             'The answer to item 9 is a safety signal. Tell someone you trust now. If in immediate danger call 112 or go to a nearby hospital. Tele-MANAS: 14416.')))),
        if (answers.isNotEmpty) Card(child: ExpansionTile(
          title: Text(tr('आपके दिए गए जवाब','Your responses')),
          subtitle: Text(tr('किस प्रश्न पर क्या चुना था देखें','Review each selected response')),
          children: List.generate(answers.length, (i) {
            final question = i < questions.length ? questions[i] : tr('प्रश्न ','Question ') + (i + 1).toString();
            final answer = answers[i];
            final answerText = answer >= 0 && answer < options.length ? options[answer] : answer.toString();
            return ListTile(dense: true,
              leading: Icon(answer > 0 ? Icons.info_outline : Icons.check_circle_outline,
                color: answer > 0 ? Colors.deepOrange : Colors.teal),
              title: Text((i + 1).toString() + '. ' + question),
              subtitle: Text(tr('चुना गया जवाब: ','Selected: ') + answerText));
          }),
        )),
        Card(color: Theme.of(context).colorScheme.secondaryContainer, child: Padding(padding: const EdgeInsets.all(16), child: Text(
          tr('आपका स्कोर आपकी पहचान नहीं है। मदद माँगना समझदारी और साहस का कदम है। यह रिपोर्ट स्क्रीनिंग के लिए है, निदान के लिए नहीं।',
             'Your score does not define you. Asking for support is wise and courageous. This report is for screening, not diagnosis.')))),
        Text(tr('विशेषज्ञ से मिलें: लक्षण बने रहें, बढ़ें, रोजमर्रा के काम प्रभावित हों या सुरक्षा की चिंता हो तो योग्य डॉक्टर/क्लिनिकल साइकोलॉजिस्ट/मनोचिकित्सक से मिलें। बच्चों के लिए बाल रोग विशेषज्ञ या बाल मानसिक-स्वास्थ्य विशेषज्ञ से सलाह लें।',
          'Meet a qualified doctor, clinical psychologist or psychiatrist if symptoms persist, worsen, affect daily life or raise safety concerns. For children, consult a pediatrician or child mental-health professional.'),
          style: const TextStyle(fontSize: 12, color: Colors.blueGrey, height: 1.4)),
      ]),
    );
  }
}
