import 'dart:async';

import 'package:flutter/material.dart';

abstract final class CallAccessToast {
  static OverlayEntry? _current;

  static void show(BuildContext context, String text) {
    if (text.isEmpty) return;
    final overlay = Overlay.of(context, rootOverlay: true);
    _current?.remove();
    _current?.dispose();
    late final OverlayEntry entry;
    entry = OverlayEntry(
        builder: (_) => _CallAccessToastView(
            text: text,
            onDispose: () {
              if (_current == entry) _current = null;
            },
            onDismiss: () {
              if (_current != entry) return;
              _current = null;
              entry.remove();
              entry.dispose();
            }));
    overlay.insert(entry);
    _current = entry;
  }
}

class _CallAccessToastView extends StatefulWidget {
  const _CallAccessToastView({required this.text, required this.onDismiss, required this.onDispose});

  final String text;
  final VoidCallback onDismiss;
  final VoidCallback onDispose;

  @override
  State<_CallAccessToastView> createState() => _CallAccessToastViewState();
}

class _CallAccessToastViewState extends State<_CallAccessToastView> {
  bool _visible = true;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), () => setState(() => _visible = false));
  }

  @override
  void dispose() {
    _timer.cancel();
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: IgnorePointer(
          child: Material(
            type: MaterialType.transparency,
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: _visible ? 1 : 0),
                duration: const Duration(milliseconds: 220),
                onEnd: () {
                  if (!_visible) widget.onDismiss();
                },
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(offset: Offset(0, 8 * (1 - value)), child: child),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: const Color(0xe014161c), borderRadius: BorderRadius.circular(10)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Text(widget.text, style: const TextStyle(color: Colors.white, fontSize: 13)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
