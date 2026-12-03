import 'package:flutter/material.dart';

import '../common/cabinet_ui.dart';

/// Three short pages. Nothing is locked behind them; "Skip" is always there.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _page = 0;

  static const _pages = [
    (
      Icons.explore_rounded,
      'Your cabinet, your guild',
      'Thirty-two skills are open from the first minute: mine and quarry, fell cedar and reel silk, smelt crucible steel, '
          'weave, throw porcelain, build wagons and hulls, and lead a small escort. Open the cabinet with the book in the top corner.',
    ),
    (
      Icons.handyman_rounded,
      'Four parallel workshops',
      'Assign work to your four slots and they run side by side. A crafter waits for the goods a gatherer brings in, so '
          'whole production lines keep going — even with the app closed.',
    ),
    (
      Icons.map_rounded,
      'The road keeps opening',
      'As your guild grows, new systems reveal themselves: caravan networks, sieges, the monsoon sea, grand wonders and the '
          'uncharted frontier. There is no rush, and nothing is ever sold to you by chance.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = palette(context);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: widget.onDone,
                child: const Text('Skip'),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pc,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final (icon, title, body) in _pages)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon, size: 84, color: p.brassText),
                          const SizedBox(height: 18),
                          Text(
                            title,
                            style: t.headlineMedium,
                            textAlign: TextAlign.center,
                          ),
                          const BrassRule(),
                          Narrative(body, style: t.bodyLarge),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _page ? p.lacquer : p.paperEdge,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _page == _pages.length - 1
                      ? widget.onDone
                      : () => _pc.nextPage(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOut,
                        ),
                  child: Text(
                    _page == _pages.length - 1 ? 'Open the cabinet' : 'Next',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
