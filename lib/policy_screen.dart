import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'mira_preferences.dart';

// Set this only after the team has a monitored contact address.
const String _contactEmail = '';
const String _team = 'Hande Kaya, Bengü Elmas and Zehra Aslan';
const String _date = '10 December 2026';

void _openPolicy(BuildContext context, {required bool privacy}) {
  FocusScope.of(context).unfocus();
  Navigator.of(context).push(MaterialPageRoute<void>(
    settings: RouteSettings(name: privacy ? '/privacy' : '/terms'),
    builder: (_) => _PolicyScreen(privacy: privacy),
  ));
}

TextStyle get _link => TextStyle(
  color: miraPrefs.accent,
  fontWeight: FontWeight.w700,
  decoration: TextDecoration.underline,
  decorationColor: miraPrefs.accent,
  decorationThickness: 1.5,
);

class PrivacyLink extends StatelessWidget {
  const PrivacyLink({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed: () => _openPolicy(context, privacy: true),
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      child: Text('Privacy Policy', style: _link.copyWith(fontSize: 15)),
    ),
  );
}

class TermsAgreement extends StatefulWidget {
  const TermsAgreement({
    super.key,
    required this.accepted,
    required this.onChanged,
    this.error,
  });

  final bool accepted;
  final ValueChanged<bool> onChanged;
  final String? error;

  @override
  State<TermsAgreement> createState() => _TermsAgreementState();
}

class _TermsAgreementState extends State<TermsAgreement> {
  late final TapGestureRecognizer _terms;
  late final TapGestureRecognizer _privacy;
  late final TapGestureRecognizer _toggle;

  @override
  void initState() {
    super.initState();
    _terms = TapGestureRecognizer()..onTap = () => _openPolicy(context, privacy: false);
    _privacy = TapGestureRecognizer()..onTap = () => _openPolicy(context, privacy: true);
    _toggle = TapGestureRecognizer()..onTap = () => widget.onChanged(!widget.accepted);
  }

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    _toggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = miraPrefs;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Checkbox(
        semanticLabel: 'Accept the Terms of Service',
        value: widget.accepted,
        onChanged: (value) => widget.onChanged(value ?? false),
        activeColor: p.button,
        checkColor: Colors.white,
        side: BorderSide(color: widget.error == null ? p.muted : p.danger, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      Expanded(child: Padding(
        padding: const EdgeInsets.only(top: 11, bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text.rich(TextSpan(
            style: TextStyle(fontSize: 15, height: 1.55, color: p.ink),
            children: [
              TextSpan(text: 'I agree to the ', recognizer: _toggle),
              TextSpan(text: 'Terms of Service', style: _link, recognizer: _terms),
              const TextSpan(text: '. Read our '),
              TextSpan(text: 'Privacy Policy', style: _link, recognizer: _privacy),
              const TextSpan(text: '.'),
            ],
          )),
          if (widget.error != null)
            Semantics(liveRegion: true, child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(widget.error!, style: TextStyle(color: p.danger, fontSize: 15)),
            )),
        ]),
      )),
    ]);
  }
}

class _PolicyScreen extends StatelessWidget {
  const _PolicyScreen({required this.privacy});
  final bool privacy;

  static const _privacySections = [
    ('Who is responsible',
      'MIRA is a Computer Engineering project at İstanbul Beykent University. The project team is $_team. This notice describes how the team would manage personal information as the operator of an online MIRA service.'),
    ('Account and sign-in',
      'We collect the details you enter, such as your name, date of birth, gender and mobile number. We use your number to send a one-time code. Your name, age and gender appear in My Information. We do not use them to target advertising.'),
    ('Reminders and settings',
      'When you add a reminder, we use its title, category, schedule, repeat days and notes to show it at the right time. When you mark it complete, we record your choice to calculate daily progress. We use your preferences to display the clock, adjust text size and configure alerts.'),
    ('Your address and contacts',
      'You can enter an address and the names, relationships and phone numbers of people you trust. We use them to display your address and help you start a call. We do not need your full address book or live location. Tell your contacts before adding their details.'),
    ('Health information is your choice',
      'Medicine names, doses, allergies, conditions, hearing and eyesight details can reveal sensitive health information. Even a reminder title can contain these details. The online service would ask separately for explicit consent before processing them. Accepting the Terms of Service does not give that consent.\n\nYou can use general reminders without sharing medical details. Withdrawing consent would stop future processing based on that consent. We would delete the affected data unless a legal duty requires us to retain it.'),
    ('Why we process information',
      'For the proposed service in Türkiye, we rely on the service agreement for information necessary to operate your account and reminders. Optional profile details require a separate lawful basis. Health features rely on explicit consent. We may process limited records to meet legal duties or protect accounts when our legitimate interests do not override your rights.'),
    ('Who can receive your data',
      'We do not sell or rent personal information, share it with advertisers or use health information for marketing. We do not give family members automatic access to your account.\n\nA hosting provider may store account records. An SMS provider needs your number and verification message. A notification provider may receive a device identifier and delivery details. Providers may use only the information needed to perform their assigned service. We may also disclose information when legally required.'),
    ('Storage and transfers',
      'The proposed online service would keep account records and reminders on a server and store some settings on your device. Before launch, we will identify the providers, storage locations and safeguards for any international transfers. We will update this notice before those transfers begin.'),
    ('What other people may see',
      'Anyone who can unlock your phone may see your profile. A lock-screen alert could reveal a medicine name. Hide notification previews in your phone settings if you prefer. Copying an address places it on your device clipboard.'),
    ('How long information is kept',
      'We keep active account information while you use the service. If you delete an entry or close your account, we remove the affected information from active use. Limited records may remain when the law requires it. Backup copies expire on the backup schedule. Removing an app from your phone does not by itself close an online account.'),
    ('Your rights in Türkiye',
      'Under Law No. 6698 (KVKK), you can ask whether your data is processed, how it is used and who receives it in Türkiye or abroad. You can request correction of inaccurate or incomplete information and deletion or destruction when the legal conditions are met. You may ask us to notify recipients of these actions.\n\nYou can object to an adverse outcome based solely on automated analysis and seek compensation for harm caused by unlawful processing. The online service must respond to a valid request as soon as possible and within 30 days. You may apply to the Personal Data Protection Board under the applicable complaint procedure.'),
    ('Changes and questions',
      'We will explain important changes in the app and request new consent when required. Contact the project team if you have questions about this version.'),
  ];

  static const _termsSections = [
    ('What MIRA does',
      'MIRA helps you plan daily routines, organize reminders and keep important details together. These terms describe the proposed online service operated by $_team. Read them before creating an account.'),
    ('Your account',
      'Use a mobile number you are authorized to use. Keep verification codes private and protect access to your phone. Check your details when they change. If someone else uses your device, sign out when you finish.'),
    ('Help from someone you trust',
      'A caregiver or family member may help you enter information. If you help someone, explain each choice, involve them in decisions and make sure you have permission or legal authority. A family relationship alone does not grant access to another person’s information.'),
    ('Health and medicines',
      'MIRA does not diagnose conditions, prescribe treatment or choose a dose. It displays what you or your helper enter. Check medication names, amounts and times against the instructions from your doctor or pharmacist. A completed reminder records a tap. It cannot confirm that a medicine was taken.'),
    ('Reminders and missed alerts',
      'Notifications may arrive late or fail because of phone settings, battery restrictions, connectivity or software problems. Check your time format and repeat days. Keep another way to remember time-sensitive tasks. Do not rely on MIRA as your only safety measure.'),
    ('Emergency calls',
      'MIRA does not monitor you, dispatch help or share your location automatically. In an emergency, use your phone’s dialer to contact local emergency services directly. The call buttons in this project only show a preview.'),
    ('Responsible use',
      'Use MIRA only for lawful purposes. Do not access someone else’s account without authorization, interfere with the service or enter information you have no right to use. You remain responsible for checking the information you enter.'),
    ('Your information and our work',
      'You retain your rights in the information you enter. We use it to provide the features you choose, as explained in the Privacy Policy. The project team retains its rights in the original design and software. Third-party components remain subject to their own licenses.'),
    ('Service availability and responsibility',
      'We may need to interrupt the service for maintenance or security updates. We cannot guarantee that every feature will always be available. These terms do not limit rights or remedies that cannot be waived under applicable law.'),
    ('Leaving the service',
      'Logging out ends your session. For the proposed online service, deleting an account would also start removal of the associated records. In this project, resetting the demo clears preferences and ends the current session. There is no online account to delete.'),
    ('Changes, law and questions',
      'We will show important updates in the app before they take effect. Turkish law applies, subject to mandatory protections available to you. These terms do not take away your right to use the competent courts or consumer dispute bodies. Contact the project team if you have questions.'),
  ];

  @override
  Widget build(BuildContext context) => MiraDisplay(builder: (context) {
    final p = miraPrefs;
    final sections = privacy ? _privacySections : _termsSections;
    final body = TextStyle(fontSize: 16, height: 1.52, color: p.ink);
    final heading = TextStyle(fontSize: 19, height: 1.3, fontWeight: FontWeight.w700, color: p.ink);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: p.page, foregroundColor: p.ink,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(
          privacy ? 'Privacy Policy' : 'Terms of Service', style: heading.copyWith(fontSize: 22))),
      ),
      body: SafeArea(child: Scrollbar(child: ListView(
        padding: const EdgeInsets.fromLTRB(19, 8, 19, 28),
        children: [
          Text('Last updated: $_date', style: body.copyWith(color: p.muted, fontSize: 14)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(color: p.tint, borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.edge)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(privacy ? Icons.lock_outline_rounded : Icons.article_outlined, color: p.accent),
                const SizedBox(width: 9),
                Expanded(child: Text('At a glance', style: heading)),
              ]),
              const SizedBox(height: 9),
              Text(privacy
                  ? 'We do not sell your information or use it for advertising. Sharing health details is optional.'
                  : 'MIRA helps you remember daily tasks. It cannot replace a caregiver, medical advice or emergency services.',
                style: body),
            ]),
          ),
          const SizedBox(height: 19),
          Text('About this version', style: heading),
          const SizedBox(height: 6),
          Text(privacy
              ? 'This project uses a local sign-in code. Use fictional details only. Profile changes and reminders stay in memory for the session. Preferences are stored on your device. Fonts may be downloaded from Google Fonts. The sections below describe the planned online service.'
              : 'This project does not send SMS codes, create online accounts, place calls or ring alarms. Use sample information only. The sections below describe the planned online service.',
            style: body),
          for (final section in sections) ...[
            const SizedBox(height: 13),
            Divider(color: p.edge),
            const SizedBox(height: 9),
            Semantics(header: true, child: Text(section.$1, style: heading)),
            const SizedBox(height: 6),
            Text(section.$2, style: body),
          ],
          const SizedBox(height: 12),
          SelectableText(_contactEmail.isEmpty ? _team : '$_team\n$_contactEmail',
            style: body.copyWith(fontWeight: FontWeight.w600, color: p.accent)),
          const SizedBox(height: 20),
          TextButton(
            onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
              builder: (_) => _PolicyScreen(privacy: !privacy))),
            child: Text(privacy ? 'Terms of Service' : 'Privacy Policy', style: _link)),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(backgroundColor: p.button, foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(54)),
            child: const Text('Go back'),
          ),
        ],
      ))),
    );
  });
}
