import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

/// Bubble kecil yang tampil di atas app ORG.
class OverlayBubble extends StatefulWidget {
  const OverlayBubble({super.key});
  @override
  State<OverlayBubble> createState() => _OverlayBubbleState();
}

class _OverlayBubbleState extends State<OverlayBubble> {
  String chord = '-';
  int mode = 1, fill = 0;
  bool flash = false;

  @override
  void initState() {
    super.initState();
    FlutterOverlayWindow.overlayListener.listen((d) {
      if (d is! Map || d['chord'] == null) return;
      final newFill = d['fill'] as int;
      setState(() {
        chord = d['chord'];
        mode = d['mode'];
        flash = newFill != fill;
        fill = newFill;
      });
      if (flash) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) setState(() => flash = false);
        });
      }
    });
  }

  void _setMode(int m) {
    setState(() => mode = m);
    FlutterOverlayWindow.shareData({'cmd': 'mode', 'value': m});
  }

  @override
  Widget build(BuildContext context) {
    final labels = ['OFF', '1 JARI', 'FULL'];
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.all(6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xE6101018),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: flash ? Colors.orangeAccent : Colors.white24, width: 2),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const Text('ORG SERIES',
                style: TextStyle(color: Colors.white70, letterSpacing: 3, fontSize: 11)),
            const Spacer(),
            GestureDetector(
              onTap: () => FlutterOverlayWindow.closeOverlay(),
              child: const Icon(Icons.close, color: Colors.white54, size: 20),
            ),
          ]),
          Text(chord,
              style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  color: flash ? Colors.orangeAccent : Colors.white)),
          Text(flash ? 'FILL-IN ▶' : ' ', style: const TextStyle(color: Colors.orangeAccent)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(labels[i]),
                  selected: mode == i,
                  onSelected: (_) => _setMode(i),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}
