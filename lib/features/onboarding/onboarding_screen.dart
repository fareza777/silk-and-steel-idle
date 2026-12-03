import 'package:flutter/material.dart';

import '../common/cabinet_ui.dart';
import '../skin/skin.dart';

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
      'astrolabe_5',
      'Your cabinet, your guild',
      'Thirty-two skills are open from the first minute: mine and quarry, fell cedar and reel silk, smelt crucible steel, '
          'weave, throw porcelain, build wagons and hulls, and lead a small escort. Pick work from the Skills medallion below.',
    ),
    (
      'water_clock_5',
      'Four parallel workshops',
      'Assign work to your four slots and they run side by side. A crafter waits for the goods a gatherer brings in, so '
          'whole production lines keep going — even with the app closed.',
    ),
    (
      'chart_6',
      'The road keeps opening',
      'As your guild grows, new systems reveal themselves: caravan networks, sieges, the monsoon sea, grand wonders and the '
          'uncharted frontier. There is no rush, and nothing is ever sold to you by chance.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A0F08),
      body: CabinetBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: widget.onDone,
                  child: const Text(
                    'Skip',
                    style: TextStyle(color: kGold, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pc,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    for (final (icon, title, body) in _pages)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: SkinPanel(
                            padding: const EdgeInsets.fromLTRB(26, 28, 26, 28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconWell(icon, size: 130),
                                const SizedBox(height: 14),
                                Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: skinTitle(context, size: 30),
                                ),
                                const Ornament(),
                                Narrative(
                                  body,
                                  style: skinBody(
                                    context,
                                    size: 16,
                                    color: kInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: i == _page ? 22 : 10,
                      height: 10,
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: i == _page ? kGold : const Color(0x88F4E9D2),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: SkinButton(
                  label: _page == _pages.length - 1
                      ? 'Open the cabinet'
                      : 'Next',
                  expand: true,
                  height: 54,
                  onPressed: _page == _pages.length - 1
                      ? widget.onDone
                      : () => _pc.nextPage(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOut,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
