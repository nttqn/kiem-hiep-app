import 'dart:async';

import 'package:flutter/material.dart';

import 'theme.dart';

/// A short line at the top of the screen that never takes a tap and fades
/// by itself (1.32.2). On the app's root overlay, so it outlives the screen
/// that showed it (shown on the way out of a fight, read in town).
void showTopNote(BuildContext context, String text, {Duration duration = const Duration(milliseconds: 3500)}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _current?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _TopNote(text: text, duration: duration, onDone: () => _drop(entry)));
  _current = entry;
  overlay.insert(entry);
}

OverlayEntry? _current;

void _drop(OverlayEntry e) {
  if (_current == e) _current = null;
  if (e.mounted) e.remove();
}

class _TopNote extends StatefulWidget {
  const _TopNote({required this.text, required this.duration, required this.onDone});
  final String text;
  final Duration duration;
  final VoidCallback onDone;

  @override
  State<_TopNote> createState() => _TopNoteState();
}

class _TopNoteState extends State<_TopNote> {
  bool _shown = false;
  Timer? _hide, _gone;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shown = true);
    });
    _hide = Timer(widget.duration, () {
      if (mounted) setState(() => _shown = false);
      _gone = Timer(const Duration(milliseconds: 400), widget.onDone);
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    _gone?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Positioned(
      top: pad.top + 6,
      left: pad.left + 90,
      right: pad.right + 90,
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _shown ? 1 : 0,
          duration: const Duration(milliseconds: 300),
          child: Center(
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xE0120A08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: gold.withValues(alpha: 0.5)),
                ),
                child: Text(widget.text,
                    textAlign: TextAlign.center, style: small.copyWith(fontSize: 12, color: cream), maxLines: 2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
