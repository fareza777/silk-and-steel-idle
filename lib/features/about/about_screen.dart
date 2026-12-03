import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:share_plus/share_plus.dart';

import '../common/cabinet_ui.dart';
import '../skin/skin.dart';

const String kAppVersion = '1.0.0';
const String kPlayUrl =
    'https://play.google.com/store/apps/details?id=com.f7developer.silkandsteel';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        Text(
          'Silk & Steel',
          style: t.displaySmall,
          textAlign: TextAlign.center,
        ),
        Text(
          'Grand Caravan & Maritime Empire Idle · v$kAppVersion',
          style: t.bodySmall,
          textAlign: TextAlign.center,
        ),
        const BrassRule(),
        const Narrative(
          'Silk & Steel is a merchant guild\'s campaign cabinet. Gather in the highlands and the pearl banks, refine and craft '
          'across forty-eight interlocking skills, run caravans along the silk roads and convoys on the monsoon, and lead a '
          'small expedition force against raiders, corsairs and fortress garrisons. Everything keeps working while you are '
          'away, and every reward is earned through play: there are no lootboxes, no chance-based purchases and no interest.',
        ),
        const SizedBox(height: 18),
        Center(child: SvgPicture.asset('assets/brand/f7_mark.svg', height: 56)),
        const SizedBox(height: 8),
        Text('F7 Developer', style: t.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        const Narrative(
          'F7 Developer makes calm, fair games and apps for Android: honest monetisation, no music in the background, no faces '
          'on characters, and content that respects its players. Thank you for playing.',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: Glyph('star', size: 24),
                label: const Text('Rate'),
                onPressed: () async {
                  final r = InAppReview.instance;
                  if (await r.isAvailable()) {
                    await r.requestReview();
                  } else {
                    await r.openStoreListing();
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                icon: Glyph('share', size: 24),
                label: const Text('Share'),
                onPressed: () => SharePlus.instance.share(
                  ShareParams(
                    text:
                        'Build a caravan and maritime empire in Silk & Steel: $kPlayUrl',
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
