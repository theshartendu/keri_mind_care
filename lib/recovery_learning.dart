import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:url_launcher/url_launcher.dart';

/// Free, bilingual recovery-learning content for the KeRi Mind Care website.
/// WHO-inspired learning cards are original adaptations, not official WHO material.
class RecoveryLearningPage extends StatelessWidget {
  const RecoveryLearningPage({super.key, required this.hindi});
  final bool hindi;

  String t(String hi, String en) => hindi ? hi : en;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF234236), Color(0xFF527A5D)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('जीवन अनमोल है', 'Every life matters'),
                        style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 8),
                    Text(t('सुधार की राह', 'Your path towards well-being'),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(
                      t('छोटे, संभव कदम। भरोसेमंद जानकारी। बिना किसी शुल्क के।',
                        'Small, manageable steps. Reliable information. Always free.'),
                      style: const TextStyle(color: Colors.white, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _notice(
                t('पहले यह जानें', 'A gentle reminder'),
                t('यह शैक्षिक Self-help सामग्री है, इलाज या व्यक्तिगत चिकित्सकीय सलाह नहीं। डिप्रेशन का उपचार उपलब्ध है। यदि लक्षण बने रहें या रोजमर्रा के जीवन को प्रभावित करें, तो डॉक्टर या मानसिक स्वास्थ्य विशेषज्ञ से बात करें।',
                  'This is educational self-help material, not treatment or individual medical advice. Depression is treatable. If symptoms persist or affect daily life, speak with a doctor or mental health professional.'),
                Icons.health_and_safety_outlined,
              ),
              const SizedBox(height: 22),
              _sectionTitle(t('वीडियो देखें', 'Watch and learn'),
                  t('वीडियो इसी वेबसाइट के अंदर चलेंगे। चलाने के लिए Play दबाएँ।',
                    'Videos play inside this website. Tap Play to start.')),
              _video(
                context,
                title: t('डिप्रेशन: लक्षण, कारण और उपचार',
                    'Depression: symptoms, causes and treatment'),
                creator: 'Dr. Praveen Tripathi Psychiatry',
                language: t('हिंदी', 'Hindi'),
                description: t('एक मनोचिकित्सक द्वारा डिप्रेशन और उपलब्ध उपचारों की जानकारी।',
                    'A psychiatrist explains depression and available treatments.'),
                videoId: 'Y8qJ_0J2qKo',
              ),
              _video(
                context,
                title: t('डिप्रेशन के लक्षण और उपचार',
                    'Depression symptoms and treatment'),
                creator: 'Dr. Ashish Mittal, MD (AIIMS)',
                language: t('हिंदी', 'Hindi'),
                description: t('लक्षणों, उपचार और सहायता लेने के बारे में जानकारी।',
                    'An overview of symptoms, treatment and seeking support.'),
                videoId: 'A_BqGh9hnLw',
              ),
              _video(
                context,
                title: t('Grounding: तनाव के समय वर्तमान में लौटना',
                    'Grounding: reconnect with the present'),
                creator: 'World Health Organization — WHO SEARO',
                language: 'English',
                description: t('WHO के Managing Stress Better वीडियो-क्रम का अभ्यास।',
                    'A practical skill from WHO’s Managing Stress Better video series.'),
                videoId: 'lW21fyxBNs4',
              ),
              const SizedBox(height: 22),
              _sectionTitle(t('आज ही एक छोटा अभ्यास करें', 'Try one small practice today'),
                  t('अपनी सुविधा के अनुसार चुनें। कोई भी अभ्यास जबरदस्ती न करें।',
                    'Choose what feels manageable. Do not force any exercise.')),
              _practice(
                context,
                icon: Icons.directions_walk,
                title: t('1. छोटा कदम / छोटी गतिविधि',
                    '1. One small activity'),
                body: t('आज का एक बहुत छोटा काम चुनें—नहाना, धूप में पाँच मिनट बैठना, पौधे में पानी देना या किसी अपने को संदेश भेजना। इसे पूरा करना ही पर्याप्त है।',
                    'Choose one very small task today—take a shower, sit in daylight for five minutes, water a plant, or message someone you trust. Completing it is enough.'),
                steps: [
                  t('काम को इतना छोटा रखें कि शुरुआत आसान लगे।',
                      'Make the task small enough to begin easily.'),
                  t('एक समय तय करें और कोशिश करें।',
                      'Choose a time and give it a try.'),
                  t('पूरा न हो तो खुद को दोष न दें; अगला छोटा मौका चुनें।',
                      'If it does not happen, do not blame yourself; choose another small opportunity.'),
                ],
              ),
              _practice(
                context,
                icon: Icons.spa_outlined,
                title: t('2. Grounding: पाँच इंद्रियों पर ध्यान',
                    '2. Grounding: notice your five senses'),
                body: t('जब मन बहुत उलझा हो, धीरे से अपने आसपास पर ध्यान लाएँ।',
                    'When your mind feels overwhelmed, gently bring attention to your surroundings.'),
                steps: [
                  t('5 चीजें देखें।', 'Notice 5 things you can see.'),
                  t('4 चीजें महसूस करें—जैसे पैर जमीन पर।',
                      'Notice 4 things you can feel, such as your feet on the floor.'),
                  t('3 आवाजें सुनें।', 'Notice 3 sounds.'),
                  t('2 गंध पहचानें और 1 स्वाद पर ध्यान दें।',
                      'Notice 2 smells and 1 taste.'),
                  t('यह कोई परीक्षा नहीं है; सहज न लगे तो रोक दें।',
                      'There is no test to pass; stop if it feels uncomfortable.'),
                ],
              ),
              _practice(
                context,
                icon: Icons.psychology_alt_outlined,
                title: t('3. विचार को पहचानें, आदेश न मानें',
                    '3. Notice a thought; you do not have to obey it'),
                body: t('कभी-कभी मन में कठोर या डराने वाले विचार आते हैं। उन्हें तथ्य मानने से पहले पहचानें: “मेरे मन में यह विचार आ रहा है कि…”',
                    'Difficult or frightening thoughts can arise. Before treating one as a fact, name it: “I am noticing the thought that…”'),
                steps: [
                  t('विचार को एक वाक्य में लिखें या मन में नाम दें।',
                      'Write the thought in one sentence or name it silently.'),
                  t('पूछें: क्या यह पूरा तथ्य है, या मन की एक व्याख्या?',
                      'Ask: Is this the whole fact, or one interpretation?'),
                  t('अब अपने अगले छोटे, उपयोगी कदम पर लौटें।',
                      'Return attention to your next small, helpful action.'),
                ],
              ),
              _practice(
                context,
                icon: Icons.favorite_border,
                title: t('4. अपने प्रति थोड़ी नरमी',
                    '4. Be a little kinder to yourself'),
                body: t('अपने आप से वैसे बात करें जैसे आप किसी परेशान दोस्त से करते।',
                    'Speak to yourself as you might speak to a friend who is struggling.'),
                steps: [
                  t('“यह समय कठिन है।”', '“This is a difficult moment.”'),
                  t('“ऐसा महसूस करने पर मैं अकेला/अकेली नहीं हूँ।”',
                      '“I am not the only person who has felt this way.”'),
                  t('“मैं अभी एक छोटा सहायक कदम चुन सकता/सकती हूँ।”',
                      '“I can choose one small supportive step now.”'),
                ],
              ),
              const SizedBox(height: 22),
              _sectionTitle(t('संगीत और शांत धुनें', 'Music and calming sounds'),
                  t('संगीत कुछ लोगों को आराम, भावनात्मक सहारा या नींद में मदद कर सकता है। यह डिप्रेशन का इलाज नहीं है।',
                    'Music may help some people relax, feel supported or prepare for sleep. It is not a treatment for depression.')),
              _video(
                context,
                title: t('मन की शांति के लिए मधुर धुन',
                    'A gentle melody for quiet reflection'),
                creator: 'Sadhguru Hindi / Sounds of Isha',
                language: t('बिना शब्दों का संगीत', 'Instrumental'),
                description: t('ध्यान या शांत बैठने के लिए एक संगीत प्रस्तुति।',
                    'An instrumental piece for meditation or quiet listening.'),
                videoId: 'HkHIdvNUKCM',
                music: true,
              ),
              _video(
                context,
                title: t('शांत बॉलीवुड इंस्ट्रूमेंटल धुनें',
                    'Soothing Bollywood instrumental collection'),
                creator: 'Tips Official',
                language: t('इंस्ट्रूमेंटल', 'Instrumental'),
                description: t('फिल्मी धुनों का वाद्य-संगीत संग्रह। यदि कोई धुन उदासी बढ़ाए तो दूसरी चुनें।',
                    'An instrumental collection. If a piece makes you feel worse, choose something else.'),
                videoId: 'U0lLGncHMO8',
                music: true,
              ),
              const SizedBox(height: 22),
              _sectionTitle(t('WHO की मुफ्त गाइड', 'Free WHO learning guide'),
                  t('मूल गाइड और ऑडियो WHO की वेबसाइट पर उपलब्ध हैं।',
                    'The original guide and audio exercises are available from WHO.')),
              _resource(
                t('तनाव के समय महत्वपूर्ण काम करना',
                    'Doing What Matters in Times of Stress'),
                t('WHO की सचित्र गाइड — मूल अंग्रेज़ी संस्करण।',
                    'WHO illustrated guide — original English edition.'),
                'https://www.who.int/publications/i/item/9789240003927',
              ),
              _resource(
                t('WHO के ऑडियो अभ्यास', 'WHO audio exercises'),
                t('Grounding, विचारों को पहचानना और खुद के प्रति दयालु होना।',
                    'Grounding, noticing thoughts and being kind to yourself.'),
                'https://www.who.int/publications/i/item/9789240003927',
              ),
              _resource(
                t('NIMHANS MindNotes', 'NIMHANS MindNotes'),
                t('सात Self-help मॉड्यूल। मूल सामग्री NIMHANS वेबसाइट पर पढ़ें।',
                    'Seven self-help modules. Read the original content on the NIMHANS website.'),
                'https://mindnotes.nimhans.ac.in/',
              ),
              const SizedBox(height: 22),
              _sectionTitle(t('मदद लेना भी एक कदम है', 'Reaching out is also a step'),
                  t('Self-help पर्याप्त न लगे तो किसी व्यक्ति से बात करें।',
                    'If self-help is not enough, talk to a person.')),
              _notice(
                'Tele-MANAS • 14416',
                t('भारत सरकार की मुफ्त, 24×7 मानसिक स्वास्थ्य सहायता सेवा। प्रशिक्षित काउंसलर से बात करें। तत्काल खतरे में 112 या नजदीकी अस्पताल से संपर्क करें।',
                    'India’s free, 24×7 mental health support service. Speak with a trained counsellor. In immediate danger, contact 112 or go to the nearest hospital.'),
                Icons.call,
              ),
              const SizedBox(height: 16),
              _notice(
                t('WHO सामग्री का श्रेय और लाइसेंस',
                    'WHO attribution and licence'),
                t('यहाँ दिए गए अभ्यास WHO की “Doing What Matters in Times of Stress: An Illustrated Guide” (World Health Organization, 2020) से प्रेरित स्वतंत्र शैक्षिक अनुकूलन हैं; यह WHO द्वारा निर्मित या अनुमोदित सामग्री नहीं है। मूल प्रकाशन CC BY-NC-SA 3.0 IGO के अंतर्गत है। WHO का लोगो उपयोग नहीं किया गया है।',
                    'The learning exercises here are an independent educational adaptation inspired by WHO’s “Doing What Matters in Times of Stress: An Illustrated Guide” (World Health Organization, 2020); they are not created or endorsed by WHO. The original publication is licensed under CC BY-NC-SA 3.0 IGO. The WHO logo is not used.'),
                Icons.copyright_outlined,
              ),
              const SizedBox(height: 8),
              Text(
                t('अनुवाद/अनुकूलन WHO द्वारा नहीं बनाया गया है। WHO इसकी सामग्री या सटीकता के लिए जिम्मेदार नहीं है। मूल अंग्रेज़ी संस्करण ही प्रामाणिक संस्करण है। इस अनुकूलन के अभ्यास CC BY-NC-SA 4.0 के अंतर्गत उपलब्ध हैं।',
                  'This translation/adaptation was not created by WHO. WHO is not responsible for its content or accuracy. The original English edition is the binding and authentic edition. These adapted learning exercises are made available under CC BY-NC-SA 4.0.'),
                style: const TextStyle(fontSize: 11, color: const Color(0xFF526457), height: 1.4),
              ),
              const SizedBox(height: 12),
              Text(
                t('YouTube वीडियो देखने के लिए इंटरनेट जरूरी है। YouTube अपने प्लेटफॉर्म पर विज्ञापन दिखा सकता है और कुछ वीडियो की उपलब्धता/Embedding उनके प्रकाशक की सेटिंग पर निर्भर करती है। यदि कोई वीडियो न चले या असहज करे, उसे रोकें और जरूरत हो तो मूल चैनल पर देखें।',
                  'Internet access is required for YouTube videos. YouTube may show platform advertisements, and playback/embedding availability depends on the publisher’s settings. If a video does not play or feels uncomfortable, stop it or open the original channel.'),
                style: const TextStyle(fontSize: 12, color: const Color(0xFF526457)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: const Color(0xFF526457), height: 1.35)),
    ]),
  );

  Widget _notice(String title, String body, IconData icon) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFE4E8D8),
      border: Border.all(color: const Color(0xFFC9D4C5)),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFF527A5D)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        Text(body, style: const TextStyle(height: 1.45)),
      ])),
    ]),
  );

  Widget _practice(BuildContext context, {
    required IconData icon,
    required String title,
    required String body,
    required List<String> steps,
  }) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ExpansionTile(
      leading: Icon(icon, color: const Color(0xFF527A5D)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(body, maxLines: 3, overflow: TextOverflow.ellipsis),
      childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
      children: [
        ...steps.map((step) => Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.check_circle_outline, size: 18, color: Color(0xFF527A5D)),
            const SizedBox(width: 9),
            Expanded(child: Text(step, style: const TextStyle(height: 1.4))),
          ]),
        )),
      ],
    ),
  );

  Widget _resource(String title, String description, String url) => Card(
    margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFE4E8D8),
        child: Icon(Icons.menu_book_outlined, color: Color(0xFF527A5D)),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(description),
      trailing: const Icon(Icons.open_in_new),
      onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
    ),
  );

  Widget _video(BuildContext context, {
    required String title,
    required String creator,
    required String language,
    required String description,
    required String videoId,
    bool music = false,
  }) => _RecoveryVideoCard(
    title: title,
    creator: creator,
    language: language,
    description: description,
    videoId: videoId,
    music: music,
    hindi: hindi,
  );
}

class _RecoveryVideoCard extends StatefulWidget {
  const _RecoveryVideoCard({
    required this.title,
    required this.creator,
    required this.language,
    required this.description,
    required this.videoId,
    required this.music,
    required this.hindi,
  });

  final String title;
  final String creator;
  final String language;
  final String description;
  final String videoId;
  final bool music;
  final bool hindi;

  @override
  State<_RecoveryVideoCard> createState() => _RecoveryVideoCardState();
}

class _RecoveryVideoCardState extends State<_RecoveryVideoCard> {
  YoutubePlayerController? _controller;
  bool _expanded = false;

  void _toggle() {
    setState(() {
      _expanded = !_expanded;
      if (_expanded && _controller == null) {
        _controller = YoutubePlayerController.fromVideoId(
          videoId: widget.videoId,
          autoPlay: false,
          params: YoutubePlayerParams(
            showControls: true,
            showFullscreenButton: true,
            strictRelatedVideos: true,
            enableCaption: true,
            captionLanguage: widget.hindi ? 'hi' : 'en',
            interfaceLanguage: widget.hindi ? 'hi' : 'en',
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE4E8D8),
          child: Icon(widget.music ? Icons.music_note : Icons.play_circle_outline,
              color: const Color(0xFF527A5D)),
        ),
        title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${widget.creator} • ${widget.language}\n${widget.description}'),
        isThreeLine: true,
        trailing: Icon(_expanded ? Icons.expand_less : Icons.play_arrow),
        onTap: _toggle,
      ),
      if (_expanded && _controller != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: YoutubePlayer(
                controller: _controller!,
                aspectRatio: 16 / 9,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse('https://www.youtube.com/watch?v=${widget.videoId}'),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: Text(widget.hindi ? 'YouTube पर खोलें' : 'Open on YouTube'),
              ),
            ),
          ]),
        ),
    ]),
  );
}
