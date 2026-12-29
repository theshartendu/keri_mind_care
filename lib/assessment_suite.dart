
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

    if (id == 'PHQ-2') {
      final score = answers.fold<int>(0, (total, answer) => total + answer);
      return {
        'score': score,
        'maxScore': 6,
        'band': score >= 3 ? 'Positive initial screen' : 'Below initial screening threshold',
        'guidance': 'A score of 3 or more suggests follow-up with a fuller depression assessment such as the PHQ-9. This is a screening result, not a diagnosis.',
      };
    }
    if (id == 'GAD-2' || id == 'GAD-7') {
      final score = answers.fold<int>(0,(v,a)=>v+a);
      final max = questions.length*3;
      final band = id == 'GAD-2' ? (score>=3?'Positive initial screen':'Below initial screening threshold')
        : (score<=4?'Minimal anxiety symptoms':score<=9?'Mild anxiety symptoms':score<=14?'Moderate anxiety symptoms':'Severe anxiety symptoms');
      return {'score':score,'maxScore':max,'band':band,'guidance':'Screening result only; not a diagnosis. Positive brief screens should be followed by a fuller assessment.'};
    }
    if (id == 'CES-D') {
      const reverse = <int>{3,7,11,15}; // zero-based positively worded items 4,8,12,16
      final score = answers.asMap().entries.fold<int>(0,(v,e)=>v+(reverse.contains(e.key)?3-e.value:e.value));
      return {'score':score,'maxScore':60,'band':score>=16?'Elevated depressive-symptom screen (16+)':'Below commonly used screening threshold',
        'guidance':'CES-D measures symptoms during the past week. A score of 16 or above is a commonly used screening threshold, not a diagnosis.'};
    }
    if (id == 'SCARED-C' || id == 'SCARED-P') {
      int sum(List<int> ix)=>ix.fold<int>(0,(v,i)=>v+answers[i]);
      const panic=[0,5,8,11,14,17,18,21,23,26,29,33,37];
      const gad=[4,6,13,20,22,27,32,34,36];
      const separation=[3,7,12,15,19,24,28,30];
      const social=[2,9,25,31,38,39,40];
      const school=[1,10,16,35];
      final p=sum(panic),g=sum(gad),s=sum(separation),so=sum(social),sc=sum(school);
      final total=p+g+s+so+sc;
      return {'score':total,'maxScore':82,'band':total>=25?'Elevated anxiety screen (25+)':'Below total screening threshold',
        'details':{
          'Panic/Somatic':{'score':p,'max':26,'band':p>=7?'At/above subscale threshold':'Below subscale threshold'},
          'Generalized Anxiety':{'score':g,'max':18,'band':g>=9?'At/above subscale threshold':'Below subscale threshold'},
          'Separation Anxiety':{'score':s,'max':16,'band':s>=5?'At/above subscale threshold':'Below subscale threshold'},
          'Social Anxiety':{'score':so,'max':14,'band':so>=8?'At/above subscale threshold':'Below subscale threshold'},
          'School Avoidance':{'score':sc,'max':8,'band':sc>=3?'At/above subscale threshold':'Below subscale threshold'}
        },
        'guidance':'SCARED is a child anxiety screening tool. Consider both child and parent forms where possible; results require contextual clinical review.'};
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
        'guidance': 'This adolescent screening measure covers the past 2 weeks. A qualified clinician should review the result.'};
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
  instruction: 'Over the last 2 weeks, how often have you been bothered by each of the following problems?',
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


final gad7 = AssessmentSpec(id:'GAD-7',title:'GAD-7',subtitle:'General anxiety • Adults 18+',minAge:18,maxAge:120,kind:'four',
 instruction:'Over the last 2 weeks, how often have you been bothered by the following problems?',
 source:'Spitzer et al.; PHQ/GAD screeners public domain. No permission required.',
 options:['Not at all','Several days','More than half the days','Nearly every day'],
 questions:['Feeling nervous, anxious, or on edge?','Not being able to stop or control worrying?','Worrying too much about different things?','Trouble relaxing?','Being so restless that it is hard to sit still?','Becoming easily annoyed or irritable?','Feeling afraid, as if something awful might happen?'].map(AssessmentQuestion.new).toList());
const phq2 = AssessmentSpec(id:'PHQ-2',title:'PHQ-2',subtitle:'Depression • Initial screen • Adults 18+',minAge:18,maxAge:120,kind:'four',
 instruction:'Over the last 2 weeks, how often have you been bothered by the following problems?',
 source:'Kroenke et al.; PHQ-2 is a public-domain screening instrument.',
 options:['Not at all','Several days','More than half the days','Nearly every day'],
 questions:[
   AssessmentQuestion('Little interest or pleasure in doing things?'),
   AssessmentQuestion('Feeling down, depressed, or hopeless?'),
 ]);

const gad2 = AssessmentSpec(id:'GAD-2',title:'GAD-2',subtitle:'Anxiety • Initial screen • Adults 18+',minAge:18,maxAge:120,kind:'four',
 instruction:'Over the last 2 weeks, how often have you been bothered by the following problems?',
 source:'Kroenke et al.; abbreviated GAD public-domain screener.',
 options:['Not at all','Several days','More than half the days','Nearly every day'],
 questions:[AssessmentQuestion('Feeling nervous, anxious, or on edge?'),AssessmentQuestion('Not being able to stop or control worrying?')]);
final cesd = AssessmentSpec(id:'CES-D',title:'CES-D',subtitle:'Depressive symptoms • Adolescents 16+ and adults',minAge:16,maxAge:120,kind:'four',
 instruction:'During the past week, how often did you feel or behave this way?',
 source:'Radloff (1977). 20-item CES-D is public domain; cite original publication.',
 options:['Rarely or none of the time (less than 1 day)','Some or a little of the time (1–2 days)','Occasionally or a moderate amount (3–4 days)','Most or all of the time (5–7 days)'],
 questions: [
    AssessmentQuestion('I was bothered by things that usually do not bother me.'),
    AssessmentQuestion('I did not feel like eating; my appetite was poor.'),
    AssessmentQuestion('I felt that I could not shake off the blues even with help from my family or friends.'),
    AssessmentQuestion('I felt that I was just as good as other people.'),
    AssessmentQuestion('I had trouble keeping my mind on what I was doing.'),
    AssessmentQuestion('I felt depressed.'),
    AssessmentQuestion('I felt that everything I did was an effort.'),
    AssessmentQuestion('I felt hopeful about the future.'),
    AssessmentQuestion('I thought my life had been a failure.'),
    AssessmentQuestion('I felt fearful.'),
    AssessmentQuestion('My sleep was restless.'),
    AssessmentQuestion('I was happy.'),
    AssessmentQuestion('I talked less than usual.'),
    AssessmentQuestion('I felt lonely.'),
    AssessmentQuestion('People were unfriendly.'),
    AssessmentQuestion('I enjoyed life.'),
    AssessmentQuestion('I had crying spells.'),
    AssessmentQuestion('I felt sad.'),
    AssessmentQuestion('I felt that people disliked me.'),
    AssessmentQuestion('I could not get going.'),
  ]);
final _scaredQuestions = <AssessmentQuestion>[
  AssessmentQuestion('When I feel frightened, it is hard for me to breathe.'),
  AssessmentQuestion('I get headaches when I am at school.'),
  AssessmentQuestion('I do not like being with people I do not know well.'),
  AssessmentQuestion('I get scared if I sleep away from home.'),
  AssessmentQuestion('I worry about other people liking me.'),
  AssessmentQuestion('When frightened, I feel like passing out.'),
  AssessmentQuestion('I am nervous.'),
  AssessmentQuestion('I follow my mother or father wherever they go.'),
  AssessmentQuestion('People tell me that I look nervous.'),
  AssessmentQuestion('I feel nervous with people I do not know well.'),
  AssessmentQuestion('I get stomachaches at school.'),
  AssessmentQuestion('When frightened, I feel like I am going crazy.'),
  AssessmentQuestion('I worry about sleeping alone.'),
  AssessmentQuestion('I worry about being as good as other children.'),
  AssessmentQuestion('When frightened, I feel like things are not real.'),
  AssessmentQuestion('I have nightmares about something bad happening to my parents.'),
  AssessmentQuestion('I worry about going to school.'),
  AssessmentQuestion('When frightened, my heart beats fast.'),
  AssessmentQuestion('I get shaky.'),
  AssessmentQuestion('I have nightmares about something bad happening to me.'),
  AssessmentQuestion('I worry about things working out for me.'),
  AssessmentQuestion('When frightened, I sweat a lot.'),
  AssessmentQuestion('I am a worrier.'),
  AssessmentQuestion('I get really frightened for no reason at all.'),
  AssessmentQuestion('I am afraid to be alone in the house.'),
  AssessmentQuestion('It is hard for me to talk with people I do not know well.'),
  AssessmentQuestion('When frightened, I feel like I am choking.'),
  AssessmentQuestion('People tell me that I worry too much.'),
  AssessmentQuestion('I do not like to be away from my family.'),
  AssessmentQuestion('I am afraid of having anxiety (or panic) attacks.'),
  AssessmentQuestion('I worry that something bad might happen to my parents.'),
  AssessmentQuestion('I feel shy with people I do not know well.'),
  AssessmentQuestion('I worry about what is going to happen in the future.'),
  AssessmentQuestion('When frightened, I feel like throwing up.'),
  AssessmentQuestion('I worry about how well I do things.'),
  AssessmentQuestion('I am scared to go to school.'),
  AssessmentQuestion('I worry about things that have already happened.'),
  AssessmentQuestion('When frightened, I feel dizzy.'),
  AssessmentQuestion('I feel nervous when I am with other children or adults and I have to do something while they watch me.'),
  AssessmentQuestion('I feel nervous when I am going to parties or places where there will be people I do not know well.'),
  AssessmentQuestion('I am shy.'),
];
final scaredChild = AssessmentSpec(id:'SCARED-C',title:'SCARED • Child',subtitle:'Anxiety • Child self-report • Ages 8–18',minAge:8,maxAge:18,kind:'three',
 instruction:'For each statement, choose how true it is for you over the past 3 months.',
 source:'Birmaher et al. (1997); SCARED 41-item child form. Freely available; cite developers.',
 options:['Not true or hardly ever true','Somewhat true or sometimes true','Very true or often true'],questions:_scaredQuestions);
final scaredParent = AssessmentSpec(id:'SCARED-P',title:'SCARED • Parent',subtitle:'Anxiety • Parent report • Ages 8–18',minAge:8,maxAge:18,kind:'three',
 instruction:'For each statement, choose how true it is for your child over the past 3 months.',
 source:'Birmaher et al. (1997); SCARED 41-item parent form. Freely available; cite developers.',
 options:['Not true or hardly ever true','Somewhat true or sometimes true','Very true or often true'],
 questions:_scaredQuestions.map((q) {
   var text = q.text;
   text = text.replaceAll('When I feel frightened,', 'When my child feels frightened,');
   text = text.replaceAll('I do not', 'My child does not');
   text = text.replaceAll('I am', 'My child is');
   text = text.replaceAll('I get', 'My child gets');
   text = text.replaceAll('I feel', 'My child feels');
   text = text.replaceAll('I have', 'My child has');
   text = text.replaceAll('I follow', 'My child follows');
   text = text.replaceAll('I worry', 'My child worries');
   text = text.replaceAll('I ', 'My child ');
   return AssessmentQuestion(text);
 }).toList());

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
    required this.onStartPhq9, required this.onStartPhq2, required this.onCompleted});
  final int? age;
  final bool hindi;
  final ValueChanged<int> onStartPhq9;
  final ValueChanged<int> onStartPhq2;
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
    if (assessmentAge == null || answers.length != spec.questions.length || answers.any((value) => value == null)) {
      return;
    }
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
      child: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 120), children: [
        Text(tr('मानसिक स्वास्थ्य आकलन', 'Mental health assessments'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(tr('उम्र के अनुसार उपयुक्त प्रश्नावली चुनें। सभी परिणाम शुरुआती स्क्रीनिंग हैं, निदान नहीं।',
          'Choose an age-appropriate questionnaire. All results are preliminary screens, not diagnoses.'),
          style: const TextStyle(color: const Color(0xFF526457))),
        const SizedBox(height: 16),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('किसका आकलन करना है?', 'Who is being assessed?'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 5),
            Text(tr('यह उम्र प्रोफाइल की उम्र से अलग चुनी जा सकती है।', 'This age can be different from the profile owner’s age.'),
              style: const TextStyle(color: const Color(0xFF526457), fontSize: 12)),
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
        _card('PHQ-2', tr('अवसाद • शुरुआती जाँच • 2 प्रश्न', 'Depression • Initial screen • 2 items'),
          assessmentAge == null ? tr('उम्र चुनें', 'Select age') : assessmentAge! >= 18 ? tr('उपलब्ध', 'Available') : tr('आयु के लिए नहीं', 'Not age-eligible'),
          assessmentAge != null && assessmentAge! >= 18,
          assessmentAge != null && assessmentAge! >= 18 ? () => widget.onStartPhq2(assessmentAge!) : null),
        _assessmentCard(gad7),
        _assessmentCard(gad2),
        _assessmentCard(dass21),

        const SizedBox(height: 12),
        _sectionTitle(tr('बुजुर्ग • 60+', 'Older adults • 60+')),
        _assessmentCard(gds15), _assessmentCard(gds30),
        const SizedBox(height: 12),
        _sectionTitle(tr('बच्चे • 4–16', 'Children • 4–16')),
        _assessmentCard(psc35),
        const SizedBox(height: 10),
        _sectionTitle(tr('बच्चे और किशोर • 4–17', 'Children and adolescents • 4–17')),
        _assessmentCard(psc17),
        const SizedBox(height: 10),
        _sectionTitle(tr('किशोर • 11–17', 'Adolescents • 11–17')),
        _assessmentCard(phqA),
        const SizedBox(height: 10),
        _sectionTitle(tr('किशोर और वयस्क • 16+', 'Adolescents and adults • 16+')),
        _assessmentCard(cesd),
        const SizedBox(height: 10),
        _sectionTitle(tr('बच्चे और किशोर • 8–18', 'Children and adolescents • 8–18')),
        _assessmentCard(scaredChild),
        _assessmentCard(scaredParent),
        const SizedBox(height: 14),
        Text(tr('हिंदी प्रश्न सरल भाषा में दिए गए हैं। ये अनुवाद आधिकारिक रूप से मान्य संस्करण का विकल्प नहीं हैं; परिणाम को सावधानी से समझें।',
          'Hindi wording is provided as a plain-language translation, not as an officially validated version. Interpret results with care.'),
          style: const TextStyle(fontSize: 12, color: const Color(0xFF526457))),
      ]),
    )));
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
  );
  Widget _notice(String text) => Container(
    margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFFE4E8D8), borderRadius: BorderRadius.circular(14)),
    child: Text(text, style: const TextStyle(height: 1.4)),
  );
  Widget _card(String title, String subtitle, String tag, bool enabled, VoidCallback? action) =>
    Padding(padding: const EdgeInsets.only(bottom: 9), child: Card(child: ListTile(
      key: ValueKey('assessment-card-' + title),
      leading: CircleAvatar(
        backgroundColor: enabled ? const Color(0x1A527A5D) : const Color(0xFF526457).withValues(alpha: .10),
        child: Icon(enabled ? Icons.fact_check_outlined : Icons.lock_outline,
          color: enabled ? const Color(0xFF527A5D) : const Color(0xFF526457))),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
      trailing: Text(tag, style: const TextStyle(fontSize: 10, color: const Color(0xFF526457), fontWeight: FontWeight.bold)),
      onTap: enabled ? action : null,
    )));

  String _localizedSubtitle(AssessmentSpec s) {
    if (!widget.hindi) return s.subtitle;
    const labels = <String,String>{
      'DASS-21':'अवसाद • चिंता • तनाव',
      'GAD-2':'चिंता • शुरुआती जाँच • वयस्क','GAD-7':'सामान्यीकृत चिंता • वयस्क',
      'GDS-15':'बुजुर्गों में अवसाद की स्क्रीनिंग • संक्षिप्त प्रश्नावली',
      'GDS-30':'बुजुर्गों में अवसाद की स्क्रीनिंग • विस्तृत प्रश्नावली',
      'PHQ-A':'किशोरों में अवसाद की स्क्रीनिंग','CES-D':'अवसाद संबंधी लक्षण • किशोर और वयस्क',
      'SCARED-C':'चिंता • बच्चे की स्वयं की रिपोर्ट • आयु 8–18',
      'SCARED-P':'चिंता • अभिभावक की रिपोर्ट • आयु 8–18',
      'PSC-17':'बाल व्यवहार चेकलिस्ट • अभिभावक/देखभालकर्ता',
      'PSC-35':'बाल व्यवहार चेकलिस्ट • अभिभावक/देखभालकर्ता',
    };
    return labels[s.id] ?? s.subtitle;
  }

  String _localizedInstruction(AssessmentSpec s) {
    if (!widget.hindi) return s.instruction;
    const labels = <String,String>{
      'DASS-21':'हर कथन पढ़ें और चुनें कि पिछले सप्ताह यह आपके ऊपर कितना लागू हुआ।',
      'GAD-2':'पिछले 2 सप्ताह में नीचे दी गई परेशानियाँ आपको कितनी बार हुईं?',
      'GAD-7':'पिछले 2 सप्ताह में नीचे दी गई परेशानियाँ आपको कितनी बार हुईं?',
      'GDS-15':'वह उत्तर चुनें जो पिछले सप्ताह आपकी स्थिति का सबसे अच्छा वर्णन करता हो।',
      'GDS-30':'वह उत्तर चुनें जो पिछले सप्ताह आपकी स्थिति का सबसे अच्छा वर्णन करता हो।',
      'PHQ-A':'पिछले 2 सप्ताह में नीचे दी गई परेशानियाँ आपको कितनी बार हुईं?',
      'CES-D':'पिछले सप्ताह आपने कितनी बार ऐसा महसूस किया या ऐसा व्यवहार किया?',
      'SCARED-C':'हर कथन के लिए चुनें कि पिछले 3 महीनों में यह आपके लिए कितना सही रहा।',
      'SCARED-P':'हर कथन के लिए चुनें कि पिछले 3 महीनों में यह आपके बच्चे के लिए कितना सही रहा।',
      'PSC-17':'बताएँ कि प्रत्येक कथन बच्चे का कितनी बार वर्णन करता है।',
      'PSC-35':'वह उत्तर चुनें जो बच्चे का सबसे अच्छा वर्णन करता हो।',
    };
    return labels[s.id] ?? s.instruction;
  }

  String _localizedOption(String id, String option) {
    if (!widget.hindi) return option;
    const common = <String,String>{
      'Not at all':'बिल्कुल नहीं','Several days':'कई दिन','More than half the days':'आधे से अधिक दिन',
      'Nearly every day':'लगभग हर दिन','Yes':'हाँ','No':'नहीं','Never':'कभी नहीं',
      'Sometimes':'कभी-कभी','Often':'अक्सर','Not true or hardly ever true':'सही नहीं या बहुत कम सही',
      'Somewhat true or sometimes true':'कुछ हद तक सही या कभी-कभी सही','Very true or often true':'बिल्कुल सही या अक्सर सही',
      'Did not apply to me at all':'बिल्कुल लागू नहीं हुआ',
      'Applied to me to some degree / some of the time':'कुछ हद तक या कुछ समय के लिए लागू हुआ',
      'Applied to me considerably / a good part of the time':'काफी हद तक या अधिकतर समय लागू हुआ',
      'Applied to me very much / most of the time':'बहुत अधिक या लगभग पूरे समय लागू हुआ',
      'Rarely or none of the time (less than 1 day)':'बहुत कम या बिल्कुल नहीं (1 दिन से कम)',
      'Some or a little of the time (1–2 days)':'कुछ समय (1–2 दिन)',
      'Occasionally or a moderate amount (3–4 days)':'कभी-कभी या मध्यम मात्रा में (3–4 दिन)',
      'Most or all of the time (5–7 days)':'अधिकतर या पूरे समय (5–7 दिन)',
    };
    return common[option] ?? option;
  }

  Widget _assessmentCard(AssessmentSpec spec) {
    final ok = eligible(spec);
    return _card(spec.title, _localizedSubtitle(spec) + ' • ' + spec.questions.length.toString() + ' ' + tr('प्रश्न', 'items'),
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
        Row(key: ValueKey('assessment-runner-${spec.id}'), children: [
          IconButton(onPressed: () => setState(() { selected = null; result = null; }), icon: const Icon(Icons.close)),
          const Icon(Icons.fact_check_outlined, color: Color(0xFF527A5D)),
          const SizedBox(width: 7),
          Expanded(child: Text(spec.title + ' • ' + tr('प्रश्न', 'Question') + ' ' + (questionIndex + 1).toString() + '/' + spec.questions.length.toString(),
            style: const TextStyle(fontWeight: FontWeight.bold))),
          Text(((progress * 100).round()).toString() + '%'),
        ]),
        ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: progress, minHeight: 7)),
        const SizedBox(height: 20),
        Text(_localizedInstruction(spec), key: ValueKey('assessment-instruction-${spec.id}'), style: const TextStyle(color: const Color(0xFF526457), height: 1.4)),
        const SizedBox(height: 16),
        Card(child: Padding(padding: const EdgeInsets.all(22),
          child: Text(widget.hindi ? AssessmentReportPage(record: {'test': spec.id}, hindi: true)._hiQuestion(spec.id, q.text) : q.text, style: const TextStyle(fontSize: 20, height: 1.4, fontWeight: FontWeight.w700)))),
        const SizedBox(height: 12),
        ...List.generate(spec.options.length, (i) => Card(child: RadioListTile<int>(
          value: i, groupValue: answers[questionIndex],
          onChanged: (v) => setState(() => answers[questionIndex] = v),
          title: Text(_localizedOption(spec.id, spec.options[i]), key: ValueKey('assessment-option-${spec.id}-${i}')),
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


  Widget _resultPage(AssessmentSpec spec, Map<String, dynamic> data) =>
      AssessmentReportPage(record: data, hindi: widget.hindi, onClose: () => setState(() { selected = null; result = null; }));}


class AssessmentReportPage extends StatelessWidget {
  const AssessmentReportPage({super.key, required this.record, required this.hindi, this.onClose});
  final Map<String, dynamic> record;
  final bool hindi;
  final VoidCallback? onClose;
  String tr(String h, String e) => hindi ? h : e;

  AssessmentSpec? get spec {
    final id = record['test']?.toString();
    for (final s in <AssessmentSpec>[phq2,gad2,gad7,cesd,scaredChild,scaredParent,dass21,gds15,gds30,phqA,psc17,psc35]) {
      if (s.id == id) return s;
    }
    return null;
  }

  String ranges(String id) {
    if (id == 'PHQ-2') return tr('0–2 कम • 3–6 आगे विस्तृत अवसाद आकलन सुझाया जाता है।','0–2 below initial screening threshold • 3–6 further depression assessment suggested.');
    if (id == 'PHQ-9' || id == 'PHQ-A') return tr(
      '0–4 न्यूनतम • 5–9 हल्का • 10–14 मध्यम • 15–19 मध्यम से गंभीर • 20–27 गंभीर',
      '0–4 Minimal • 5–9 Mild • 10–14 Moderate • 15–19 Moderately severe • 20–27 Severe');
    if (id == 'CES-D') return tr('0–15 कम • 16+ स्क्रीनिंग में बढ़े हुए लक्षण; यह निदान नहीं है।','0–15 lower • 16+ elevated screen; not a diagnosis.');
    if (id == 'GAD-2') return tr('0–2 कम • 3+ आगे विस्तृत आकलन सुझाया जाता है।','0–2 lower • 3+ follow-up assessment suggested.');
    if (id == 'GAD-7') return tr('0–4 न्यूनतम • 5–9 हल्का • 10–14 मध्यम • 15–21 गंभीर','0–4 minimal • 5–9 mild • 10–14 moderate • 15–21 severe');
    if (id.startsWith('SCARED')) return tr('कुल 25+ तथा उप-पैमाने की सीमाएँ आगे मूल्यांकन का संकेत हैं।','Total 25+ and subscale cutoffs suggest follow-up.');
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

  String _hiQuestion(String id,String q) {
    const translations = <String,String>{

      'I found it hard to wind down.':'मेरे लिए मन और शरीर को शांत करना कठिन था।',
      'I was aware of dryness of my mouth.':'मुझे मुँह सूखने का एहसास हुआ।',
      'I couldn’t seem to experience any positive feeling at all.':'मुझे कोई भी सकारात्मक भावना महसूस नहीं हो पा रही थी।',
      'I experienced breathing difficulty (e.g., excessively rapid breathing or breathlessness in the absence of physical exertion).':'मुझे साँस लेने में कठिनाई हुई, जैसे बिना शारीरिक मेहनत के तेज साँस चलना या साँस फूलना।',
      'I found it difficult to work up the initiative to do things.':'किसी काम को शुरू करने की पहल करना मेरे लिए कठिन था।',
      'I tended to over-react to situations.':'मैं परिस्थितियों पर जरूरत से ज्यादा प्रतिक्रिया देता/देती था/थी।',
      'I experienced trembling (e.g., in the hands).':'मुझे कंपन महसूस हुआ, जैसे हाथों में काँपना।',
      'I felt that I was using a lot of nervous energy.':'मुझे लगा कि मैं बहुत अधिक मानसिक बेचैनी में ऊर्जा खर्च कर रहा/रही हूँ।',
      'I was worried about situations in which I might panic and make a fool of myself.':'मुझे ऐसी परिस्थितियों की चिंता थी जिनमें घबराकर मैं खुद को शर्मिंदा कर सकता/सकती था/थी।',
      'I felt that I had nothing to look forward to.':'मुझे लगा कि आगे देखने या उम्मीद करने के लिए कुछ नहीं है।',
      'I found myself getting agitated.':'मैं खुद को बेचैन और उत्तेजित महसूस कर रहा/रही था/थी।',
      'I found it difficult to relax.':'मेरे लिए तनावमुक्त होना कठिन था।',
      'I felt down-hearted and blue.':'मैं उदास और मायूस महसूस कर रहा/रही था/थी।',
      'I was intolerant of anything that kept me from getting on with what I was doing.':'जो चीज मुझे अपना काम जारी रखने से रोकती थी, उसे सहन करना मेरे लिए कठिन था।',
      'I felt I was close to panic.':'मुझे लगा कि मैं घबराहट के दौरे के करीब हूँ।',
      'I was unable to become enthusiastic about anything.':'मैं किसी भी चीज के प्रति उत्साह महसूस नहीं कर पा रहा/रही था/थी।',
      'I felt I wasn’t worth much as a person.':'मुझे लगा कि एक व्यक्ति के रूप में मेरी कोई खास कीमत नहीं है।',
      'I felt that I was rather touchy.':'मुझे लगा कि मैं छोटी बातों पर जल्दी चिढ़ जाता/जाती था/थी।',
      'I was aware of the action of my heart in the absence of physical exertion (e.g., increased heart rate or a skipped beat).':'बिना शारीरिक मेहनत के भी मुझे अपने दिल की धड़कन असामान्य रूप से तेज या अनियमित महसूस हुई।',
      'I felt scared without any good reason.':'मुझे बिना किसी स्पष्ट कारण के डर लगा।',
      'I felt that life was meaningless.':'मुझे लगा कि जीवन का कोई अर्थ नहीं है।',
      'When I feel frightened, it is hard for me to breathe.':'डर लगने पर मेरे लिए साँस लेना कठिन हो जाता है।',
      'Fidgety, unable to sit still':'बेचैन रहना और स्थिर बैठ न पाना।',
      'Feels sad, unhappy':'उदास या दुखी महसूस करना।',
      'Daydreams too much':'बहुत अधिक ख्यालों में खोए रहना।',
      'Refuses to share':'दूसरों के साथ चीजें बाँटने से मना करना।',
      'Does not understand other people’s feelings':'दूसरे लोगों की भावनाओं को न समझ पाना।',
      'Feels hopeless':'निराश महसूस करना।',
      'Has trouble concentrating':'ध्यान केंद्रित करने में कठिनाई होना।',
      'Fights with other children':'दूसरे बच्चों से झगड़ा करना।',
      'Is down on him or herself':'अपने बारे में नकारात्मक महसूस करना।',
      'Blames others for his or her troubles':'अपनी परेशानियों के लिए दूसरों को दोष देना।',
      'Seems to be having less fun':'पहले की तुलना में कम आनंद लेना।',
      'Does not listen to rules':'नियमों का पालन न करना।',
      'Acts as if driven by a motor':'बहुत अधिक सक्रिय रहना, मानो कोई मोटर चला रही हो।',
      'Teases others':'दूसरों को चिढ़ाना।',
      'Worries a lot':'बहुत अधिक चिंता करना।',
      'Takes things that do not belong to him or her':'दूसरों की चीजें ले लेना।',
      'Distracted easily':'आसानी से ध्यान भटक जाना।',
      'Complains of aches and pains':'दर्द या शारीरिक तकलीफ की शिकायत करना।',
      'Spends more time alone':'अकेले अधिक समय बिताना।',
      'Tires easily, has little energy':'जल्दी थक जाना या ऊर्जा कम होना।',
      'Has trouble with a teacher':'शिक्षक के साथ परेशानी होना।',
      'Less interested in school':'स्कूल में रुचि कम होना।',
      'Is afraid of new situations':'नई परिस्थितियों से डरना।',
      'Is irritable, angry':'चिड़चिड़ा या गुस्से में रहना।',
      'Less interested in friends':'दोस्तों में रुचि कम होना।',
      'Absent from school':'स्कूल से अनुपस्थित रहना।',
      'School grades dropping':'स्कूल के अंकों में गिरावट आना।',
      'Visits the doctor with doctor finding nothing wrong':'डॉक्टर के पास जाना, जबकि जाँच में कोई स्पष्ट समस्या न मिले।',
      'Has trouble sleeping':'सोने में कठिनाई होना।',
      'Wants to be with you more than before':'पहले की तुलना में आपके साथ अधिक रहना चाहना।',
      'Feels he or she is bad':'खुद को बुरा समझना।',
      'Takes unnecessary risks':'बिना जरूरत जोखिम उठाना।',
      'Gets hurt frequently':'बार-बार चोट लगना।',
      'Acts younger than children his or her age':'अपनी उम्र के बच्चों की तुलना में छोटों जैसा व्यवहार करना।',
      'Does not show feelings':'अपनी भावनाएँ व्यक्त न करना।',
      'Little interest or pleasure in doing things?':'काम करने या पसंदीदा गतिविधियों में रुचि या आनंद कम होना?',
      'Feeling down, depressed, or hopeless?':'उदास, अवसादग्रस्त या निराश महसूस करना?',
      'Feeling nervous, anxious, or on edge?':'घबराहट, चिंता या बेचैनी महसूस करना?',
      'Not being able to stop or control worrying?':'चिंता को रोकने या नियंत्रित करने में कठिनाई?',
      'Worrying too much about different things?':'अलग-अलग बातों को लेकर बहुत अधिक चिंता करना?',
      'Trouble relaxing?':'आराम करने या तनावमुक्त होने में कठिनाई?',
      'Being so restless that it is hard to sit still?':'इतनी बेचैनी कि स्थिर बैठना कठिन हो?',
      'Becoming easily annoyed or irritable?':'आसानी से चिढ़ना या झुंझलाना?',
      'Feeling afraid, as if something awful might happen?':'ऐसा डर लगना जैसे कुछ बहुत बुरा होने वाला हो?',
      'I was bothered by things that usually do not bother me.':'ऐसी बातों से परेशान होना जो आमतौर पर परेशान नहीं करतीं।',
      'I did not feel like eating; my appetite was poor.':'खाने की इच्छा न होना या भूख कम लगना।',
      'I felt that I could not shake off the blues even with help from my family or friends.':'परिवार या मित्रों की मदद के बावजूद उदासी दूर न कर पाना।',
      'I felt that I was just as good as other people.':'महसूस करना कि मैं दूसरे लोगों जितना ही अच्छा/अच्छी हूँ।',
      'I had trouble keeping my mind on what I was doing.':'किसी काम पर ध्यान बनाए रखने में कठिनाई होना।',
      'I felt depressed.':'अवसादग्रस्त महसूस करना।',
      'I felt that everything I did was an effort.':'हर काम करने में बहुत प्रयास लगना।',
      'I felt hopeful about the future.':'भविष्य के प्रति आशा महसूस करना।',
      'I thought my life had been a failure.':'महसूस करना कि मेरा जीवन असफल रहा है।',
      'I felt fearful.':'डर महसूस करना।',
      'My sleep was restless.':'नींद बेचैन या बाधित रहना।',
      'I was happy.':'खुश महसूस करना।',
      'I talked less than usual.':'सामान्य से कम बात करना।',
      'I felt lonely.':'अकेलापन महसूस करना।',
      'People were unfriendly.':'लोगों का व्यवहार मित्रतापूर्ण न लगना।',
      'I enjoyed life.':'जीवन का आनंद लेना।',
      'I had crying spells.':'बार-बार रोने का मन होना या रो पड़ना।',
      'I felt sad.':'दुखी महसूस करना।',
      'I felt that people disliked me.':'महसूस करना कि लोग मुझे पसंद नहीं करते।',
      'I could not get going.':'किसी काम की शुरुआत करने में कठिनाई होना।',
    };
    if(translations.containsKey(q)) return translations[q]!;
    if(id.startsWith('SCARED')) return _scaredHindi(q);
    if(id=='GDS-15'||id=='GDS-30') return _gdsHindi(q);
    if(id=='PHQ-A' || id=='PHQ-2') return _phqHindi(q);
    return q;
  }
  String _scaredHindi(String q) {
    const m=<String,String>{
      'When I feel frightened, it is hard for me to breathe.':'डर लगने पर मुझे साँस लेने में कठिनाई होती है।',
      'When frightened, I feel nervous.':'डर लगने पर मुझे घबराहट होती है।','I get headaches when I am at school.':'स्कूल में मुझे सिरदर्द होता है।',
      'I do not like being with people I do not know well.':'जिन लोगों को अच्छी तरह नहीं जानता/जानती, उनके साथ रहना पसंद नहीं।',
      'I get scared if I sleep away from home.':'घर से दूर सोने पर मुझे डर लगता है।','I worry about other people liking me.':'मैं चिंता करता/करती हूँ कि दूसरे लोग मुझे पसंद करेंगे या नहीं।',
      'When frightened, I feel like passing out.':'डर लगने पर लगता है कि मैं बेहोश हो जाऊँगा/जाऊँगी।','I am nervous.':'मुझे घबराहट रहती है।',
      'I follow my mother or father wherever they go.':'मैं जहाँ भी माँ या पिता जाते हैं, उनके पीछे-पीछे जाता/जाती हूँ।',
      'People tell me that I look nervous.':'लोग कहते हैं कि मैं घबराया/घबराई हुआ/हुई दिखता/दिखती हूँ।',
      'I feel nervous with people I do not know well.':'अपरिचित लोगों के साथ मुझे घबराहट होती है।',
      'I get stomachaches at school.':'स्कूल में मेरे पेट में दर्द होता है।','When frightened, I feel like I am going crazy.':'डर लगने पर लगता है कि मेरा मानसिक संतुलन बिगड़ रहा है।',
      'I worry about sleeping alone.':'मैं अकेले सोने को लेकर चिंतित रहता/रहती हूँ।','I worry about being as good as other children.':'मैं चिंता करता/करती हूँ कि क्या मैं दूसरे बच्चों जितना अच्छा/अच्छी हूँ।',
      'When frightened, I feel like things are not real.':'डर लगने पर चीजें वास्तविक नहीं लगतीं।','I have nightmares about something bad happening to my parents.':'मुझे सपने आते हैं कि मेरे माता-पिता के साथ कुछ बुरा हो रहा है।',
      'I worry about going to school.':'मैं स्कूल जाने को लेकर चिंतित रहता/रहती हूँ।','When frightened, my heart beats fast.':'डर लगने पर मेरा दिल तेजी से धड़कता है।',
      'I get shaky.':'मेरा शरीर काँपने लगता है।','I have nightmares about something bad happening to me.':'मुझे सपने आते हैं कि मेरे साथ कुछ बुरा हो रहा है।',
      'I worry about things working out for me.':'मैं चिंता करता/करती हूँ कि मेरे काम ठीक से होंगे या नहीं।','When frightened, I sweat a lot.':'डर लगने पर मुझे बहुत पसीना आता है।',
      'I am a worrier.':'मैं बहुत चिंता करने वाला/वाली हूँ।','I get really frightened for no reason at all.':'बिना किसी स्पष्ट कारण के मुझे बहुत डर लगता है।',
      'I am afraid to be alone in the house.':'मुझे घर में अकेले रहने से डर लगता है।','It is hard for me to talk with people I do not know well.':'अपरिचित लोगों से बात करना मेरे लिए कठिन है।',
      'When frightened, I feel like I am choking.':'डर लगने पर ऐसा लगता है जैसे मेरा दम घुट रहा हो।','People tell me that I worry too much.':'लोग कहते हैं कि मैं बहुत ज्यादा चिंता करता/करती हूँ।',
      'I do not like to be away from my family.':'मुझे अपने परिवार से दूर रहना पसंद नहीं।','I am afraid of having anxiety (or panic) attacks.':'मुझे चिंता या घबराहट के दौरे पड़ने का डर है।',
      'I worry that something bad might happen to my parents.':'मुझे चिंता रहती है कि मेरे माता-पिता के साथ कुछ बुरा न हो जाए।',
      'I feel shy with people I do not know well.':'अपरिचित लोगों के सामने मुझे झिझक होती है।','I worry about what is going to happen in the future.':'मैं भविष्य में क्या होगा, इसे लेकर चिंतित रहता/रहती हूँ।',
      'When frightened, I feel like throwing up.':'डर लगने पर उल्टी जैसा महसूस होता है।','I worry about how well I do things.':'मैं अपने काम की गुणवत्ता को लेकर चिंतित रहता/रहती हूँ।',
      'I am scared to go to school.':'मुझे स्कूल जाने से डर लगता है।','I worry about things that have already happened.':'मैं बीती हुई बातों को लेकर चिंता करता/करती हूँ।',
      'When frightened, I feel dizzy.':'डर लगने पर मुझे चक्कर आते हैं।','I feel nervous when I am with other children or adults and I have to do something while they watch me.':'जब दूसरे बच्चे या बड़े मुझे देखते हुए कोई काम करवाते हैं, तो मुझे घबराहट होती है।',
      'I feel nervous when I am going to parties or places where there will be people I do not know well.':'पार्टी या ऐसी जगह जाने पर जहाँ अपरिचित लोग हों, मुझे घबराहट होती है।',
      'I am shy.':'मैं संकोची हूँ।'
    };
    return m[q]??q;
  }
  String _gdsHindi(String q) {
    const m=<String,String>{
      'Are you basically satisfied with your life?':'क्या आप कुल मिलाकर अपने जीवन से संतुष्ट हैं?',
      'Have you dropped many of your activities and interests?':'क्या आपने अपनी कई गतिविधियाँ और रुचियाँ छोड़ दी हैं?',
      'Do you feel that your life is empty?':'क्या आपको अपना जीवन खाली-खाली लगता है?','Do you often get bored?':'क्या आप अक्सर ऊब जाते/जाती हैं?',
      'Are you hopeful about the future?':'क्या आपको भविष्य से आशा है?','Are you bothered by thoughts you can’t get out of your head?':'क्या कुछ विचार आपके मन से नहीं निकलते और परेशान करते हैं?',
      'Are you in good spirits most of the time?':'क्या आप अधिकतर समय प्रसन्न रहते/रहती हैं?','Are you afraid that something bad is going to happen to you?':'क्या आपको डर रहता है कि आपके साथ कुछ बुरा होगा?',
      'Do you feel happy most of the time?':'क्या आप अधिकतर समय खुश रहते/रहती हैं?','Do you often feel helpless?':'क्या आप अक्सर असहाय महसूस करते/करती हैं?',
      'Do you often get restless and fidgety?':'क्या आप अक्सर बेचैन रहते/रहती हैं?','Do you prefer to stay at home, rather than going out and doing new things?':'क्या बाहर जाकर नई चीजें करने के बजाय घर पर रहना पसंद करते/करती हैं?',
      'Do you frequently worry about the future?':'क्या आप भविष्य को लेकर अक्सर चिंतित रहते/रहती हैं?','Do you feel you have more problems with memory than most?':'क्या आपको लगता है कि आपकी याददाश्त की समस्या अधिकांश लोगों से अधिक है?',
      'Do you think it is wonderful to be alive now?':'क्या आपको लगता है कि अभी जीवित होना बहुत अच्छी बात है?','Do you often feel downhearted and blue?':'क्या आप अक्सर उदास और निराश महसूस करते/करती हैं?',
      'Do you feel pretty worthless the way you are now?':'क्या आपको लगता है कि वर्तमान स्थिति में आपका कोई मूल्य नहीं है?','Do you worry a lot about the past?':'क्या आप बीती बातों को लेकर बहुत चिंता करते/करती हैं?',
      'Do you find life very exciting?':'क्या आपको जीवन बहुत रोमांचक लगता है?','Is it hard for you to get started on new projects?':'क्या आपके लिए नए काम शुरू करना कठिन है?',
      'Do you feel full of energy?':'क्या आप ऊर्जा से भरपूर महसूस करते/करती हैं?','Do you feel that your situation is hopeless?':'क्या आपको लगता है कि आपकी स्थिति निराशाजनक है?',
      'Do you think that most people are better off than you are?':'क्या आपको लगता है कि अधिकांश लोग आपसे बेहतर स्थिति में हैं?','Do you frequently get upset over little things?':'क्या छोटी-छोटी बातों पर आप अक्सर परेशान हो जाते/जाती हैं?',
      'Do you frequently feel like crying?':'क्या आपका अक्सर रोने का मन करता है?','Do you have trouble concentrating?':'क्या आपको ध्यान केंद्रित करने में कठिनाई होती है?',
      'Do you enjoy getting up in the morning?':'क्या आपको सुबह उठना अच्छा लगता है?','Do you prefer to avoid social gatherings?':'क्या आप सामाजिक आयोजनों से बचना पसंद करते/करती हैं?',
      'Is it easy for you to make decisions?':'क्या आपके लिए निर्णय लेना आसान है?','Is your mind as clear as it used to be?':'क्या आपका मन पहले की तरह स्पष्ट रहता है?'
    }; return m[q]??q;
  }
  String _phqHindi(String q) {
    const m=<String,String>{
      'Feeling down, depressed, irritable, or hopeless?':'उदास, अवसादग्रस्त, चिड़चिड़ा या निराश महसूस करना?',
      'Feeling down, depressed, or hopeless?':'उदास, अवसादग्रस्त या निराश महसूस करना?',
      'Little interest or pleasure in doing things?':'काम करने या पसंदीदा गतिविधियों में रुचि या आनंद कम होना?','Trouble falling asleep, staying asleep, or sleeping too much?':'नींद आने, सोते रहने या बहुत अधिक सोने में कठिनाई?',
      'Poor appetite, weight loss, or overeating?':'भूख कम लगना, वजन घटना या बहुत अधिक खाना?','Feeling tired, or having little energy?':'थकान या ऊर्जा की कमी महसूस करना?',
      'Feeling bad about yourself—or feeling that you are a failure, or that you have let yourself or your family down?':'अपने बारे में बुरा महसूस करना, खुद को असफल समझना या परिवार को निराश करने का भाव?',
      'Trouble concentrating on things like school work, reading, or watching TV?':'पढ़ाई, पढ़ने या टीवी देखने जैसी गतिविधियों में ध्यान लगाने में कठिनाई?',
      'Moving or speaking so slowly that other people could have noticed? Or the opposite—being so fidgety or restless that you were moving around a lot more than usual?':'इतना धीमे चलना या बोलना कि दूसरों ने ध्यान दिया हो, या सामान्य से बहुत अधिक बेचैन रहना?',
      'Thoughts that you would be better off dead, or of hurting yourself in some way?':'यह विचार आना कि मर जाना बेहतर होगा या खुद को किसी तरह नुकसान पहुँचाना?'
    }; return m[q]??q;
  }

  String advice(String id, String band, bool safety) {
    if (id == 'PHQ-2') return tr(
      'यह दो प्रश्नों वाली शुरुआती जाँच है। 3 या अधिक स्कोर पर PHQ-9 जैसे विस्तृत आकलन या योग्य स्वास्थ्यकर्मी से बातचीत उपयोगी हो सकती है। कम स्कोर होने पर भी परेशानी बनी रहे तो सहायता लें। यह निदान नहीं है।',
      'This is a brief two-item initial screen. A score of 3 or more may warrant a fuller assessment such as the PHQ-9 or a conversation with a qualified health professional. Seek support if concerns persist even with a lower score. This is not a diagnosis.');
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
    final phq9En = <String>[
      'Little interest or pleasure in doing things','Feeling down, depressed, or hopeless',
      'Trouble falling or staying asleep, or sleeping too much','Feeling tired or having little energy',
      'Poor appetite or overeating','Feeling bad about yourself or that you are a failure',
      'Trouble concentrating on things','Moving/speaking slowly or being unusually restless',
      'Thoughts of being better off dead or of hurting yourself',
    ];
    final phq9Hi = <String>[
      'काम करने या पसंदीदा गतिविधियों में रुचि या आनंद कम होना',
      'उदास, निराश या हताश महसूस करना',
      'नींद आने में कठिनाई, नींद बीच में खुलना या बहुत अधिक सोना',
      'थकान महसूस करना या ऊर्जा की कमी होना',
      'भूख कम लगना या जरूरत से ज्यादा खाना',
      'अपने बारे में बुरा महसूस करना या खुद को असफल समझना',
      'काम, पढ़ाई, पढ़ने या टीवी देखते समय ध्यान लगाने में कठिनाई',
      'बोलने या चलने की गति धीमी होना, या सामान्य से अधिक बेचैन रहना',
      'मर जाने या खुद को नुकसान पहुँचाने के विचार आना',
    ];
    final options = id == 'PHQ-9'
      ? (hindi ? ['बिल्कुल नहीं','कई दिन','आधे से अधिक दिन','लगभग हर दिन'] : ['Not at all','Several days','More than half the days','Nearly every day'])
      : (selectedSpec?.options ?? <String>[]);
    final questions = id == 'PHQ-9' ? (hindi ? phq9Hi : phq9En) : (hindi ? qTexts.map((q)=>_hiQuestion(id,q)).toList() : qTexts);
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: onClose ?? () => Navigator.maybePop(context)), title: Text(tr('आकलन रिपोर्ट','Assessment report'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 120), children: [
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
          const SizedBox(height: 7), Text(hindi ? 'यह प्रश्नावली शुरुआती स्क्रीनिंग के लिए है, निदान के लिए नहीं। स्कोर को व्यक्ति की परिस्थिति और रोजमर्रा के अनुभवों के साथ समझें।' : (record['guidance'] ?? '').toString(), style: const TextStyle(height: 1.45)),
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
                color: answer > 0 ? Colors.deepOrange : const Color(0xFF527A5D)),
              title: Text((i + 1).toString() + '. ' + question),
              subtitle: Text(tr('चुना गया जवाब: ','Selected: ') + answerText));
          }),
        )),
        Card(color: Theme.of(context).colorScheme.secondaryContainer, child: Padding(padding: const EdgeInsets.all(16), child: Text(
          tr('आपका स्कोर आपकी पहचान नहीं है। मदद माँगना समझदारी और साहस का कदम है। यह रिपोर्ट स्क्रीनिंग के लिए है, निदान के लिए नहीं।',
             'Your score does not define you. Asking for support is wise and courageous. This report is for screening, not diagnosis.')))),
        Text(tr('विशेषज्ञ से मिलें: लक्षण बने रहें, बढ़ें, रोजमर्रा के काम प्रभावित हों या सुरक्षा की चिंता हो तो योग्य डॉक्टर/क्लिनिकल साइकोलॉजिस्ट/मनोचिकित्सक से मिलें। बच्चों के लिए बाल रोग विशेषज्ञ या बाल मानसिक-स्वास्थ्य विशेषज्ञ से सलाह लें।',
          'Meet a qualified doctor, clinical psychologist or psychiatrist if symptoms persist, worsen, affect daily life or raise safety concerns. For children, consult a pediatrician or child mental-health professional.'),
          style: const TextStyle(fontSize: 12, color: const Color(0xFF526457), height: 1.4)),
      ]),
    );
  }
}
