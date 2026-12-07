import 'dart:async';

import 'package:flutter/material.dart';

import '../common/cabinet_ui.dart';
import 'skin.dart';

/// A parchment slip that slides down from the top beam and fades away.
void showSkinToast(
  BuildContext context,
  String title, {
  String? body,
  String? icon,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Toast(
      title: title,
      body: body,
      icon: icon,
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.title,
    required this.onDone,
    this.body,
    this.icon,
  });
  final String title;
  final String? body;
  final String? icon;
  final VoidCallback onDone;
  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2800), _close);
  }

  Future<void> _close() async {
    _timer?.cancel();
    if (!mounted) return;
    await _c.reverse();
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + 64;
    return Positioned(
      top: top,
      left: 14,
      right: 14,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, -.4),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack)),
        child: FadeTransition(
          opacity: _c,
          child: Material(
            type: MaterialType.transparency,
            child: GestureDetector(
              onTap: _close,
              child: SkinPanel(
                leather: false,
                glow: true,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    if (widget.icon != null) ...[
                      BakedIcon(widget.icon!, size: 34),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: skinTitle(context, size: 17, color: kInk),
                          ),
                          if (widget.body != null)
                            Text(
                              widget.body!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: skinBody(context, size: 13, color: kInk),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A leather-and-parchment dialog with a gold title and plaque buttons.
Future<T?> showSkinDialog<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  String? icon,
  List<Widget> actions = const [],
  bool scroll = true,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: title,
  barrierColor: const Color(0xAA0C0703),
  transitionDuration: const Duration(milliseconds: 280),
  pageBuilder: (c, _, _) => SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: Material(
          type: MaterialType.transparency,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 440,
              maxHeight: MediaQuery.sizeOf(c).height * .8,
            ),
            child: SkinPanel(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) BakedIcon(icon, size: 72),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: skinTitle(c, size: 22),
                  ),
                  const Ornament(),
                  Flexible(
                    child: scroll ? SingleChildScrollView(child: child) : child,
                  ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: actions,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  ),
  transitionBuilder: (_, a, _, child) => FadeTransition(
    opacity: a,
    child: ScaleTransition(
      scale: Tween(
        begin: .9,
        end: 1.0,
      ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
      child: child,
    ),
  ),
);

/// Yes/no confirmation on the skin. Resolves true on confirm.
Future<bool> confirmSkin(
  BuildContext context, {
  required String title,
  required String body,
  String confirm = 'Confirm',
  String? icon,
}) async =>
    await showSkinDialog<bool>(
      context,
      title: title,
      icon: icon,
      child: Narrative(body, style: skinBody(context, size: 14)),
      actions: [
        Builder(
          builder: (c) => SkinButton(
            label: 'Cancel',
            style: SkinButtonStyle.verdigris,
            onPressed: () => Navigator.pop(c, false),
          ),
        ),
        Builder(
          builder: (c) => SkinButton(
            label: confirm,
            onPressed: () => Navigator.pop(c, true),
          ),
        ),
      ],
    ) ??
    false;
