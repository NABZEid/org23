import 'package:flutter/material.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'chord_engine.dart';
import 'controller.dart';
import 'overlay_widget.dart';

void main() => runApp(const OrgApp());

/// Entry point untuk jendela overlay (di atas app lain)
@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: OverlayBubble()));
}

class OrgApp extends StatelessWidget {
  const OrgApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'ORG SERIES',
        theme: ThemeData.dark(useMaterial3: true)
            .copyWith(scaffoldBackgroundColor: const Color(0xFF08080D)),
        home: const SplashScreen(),
      );
}

// ---------------- Loading screen ----------------
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..forward();

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        Navigator.of(context)
            .pushReplacement(MaterialPageRoute(builder: (_) => const HomePage()));
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Opacity(
              opacity: Curves.easeIn.transform((_c.value * 3).clamp(0, 1)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('ORG',
                    style: TextStyle(fontSize: 72, fontWeight: FontWeight.w900, letterSpacing: 10)),
                const Text('SERIES',
                    style: TextStyle(fontSize: 26, letterSpacing: 16, color: Colors.orangeAccent)),
                const SizedBox(height: 40),
                SizedBox(
                    width: 220,
                    child: LinearProgressIndicator(value: _c.value, minHeight: 4)),
                const SizedBox(height: 10),
                const Text('Loading...', style: TextStyle(color: Colors.white38)),
              ]),
            ),
          ),
        ),
      );
}

// ---------------- Home ----------------
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final c = OrgController();

  @override
  void initState() {
    super.initState();
    c.init();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, __) => Scaffold(
          appBar: AppBar(title: const Text('ORG SERIES'), centerTitle: true),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Center(
              child: Text(c.chord?.name ?? '-',
                  style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w800)),
            ),
            Center(child: Text('Fill-in terpicu: ${c.fillCount}x',
                style: const TextStyle(color: Colors.orangeAccent))),
            const SizedBox(height: 16),
            SegmentedButton<ChordMode>(
              segments: const [
                ButtonSegment(value: ChordMode.off, label: Text('OFF')),
                ButtonSegment(value: ChordMode.singleFinger, label: Text('1 Jari')),
                ButtonSegment(value: ChordMode.fullFinger, label: Text('Full')),
              ],
              selected: {c.mode},
              onSelectionChanged: (s) => c.setMode(s.first),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: c.toggleOverlay,
              icon: Icon(c.overlayOn ? Icons.layers_clear : Icons.layers),
              label: Text(c.overlayOn ? 'Tutup overlay' : 'Tampilkan di atas app ORG'),
            ),
            const Divider(height: 32),
            const Text('MIDI Keyboard', style: TextStyle(fontWeight: FontWeight.bold)),
            for (final MidiDevice d in c.devices)
              ListTile(
                title: Text(d.name),
                subtitle: Text(d.type),
                trailing: c.connected?.id == d.id ? const Icon(Icons.check_circle) : null,
                onTap: () => c.connect(d),
              ),
            TextButton(onPressed: c.refreshDevices, child: const Text('Refresh perangkat')),
            const Divider(height: 32),
            Text('Batas chord (split): nada ${c.splitNote} — tuts di kiri = chord'),
            Slider(
              min: 36, max: 84, divisions: 48, value: c.splitNote.toDouble(),
              onChanged: (v) => setState(() => c.splitNote = v.round()),
            ),
            Text('Fill-in dikirim sebagai Note ${c.fillNote} (ch ${c.fillChannel + 1})'),
            Slider(
              min: 0, max: 127, divisions: 127, value: c.fillNote.toDouble(),
              onChanged: (v) => setState(() => c.fillNote = v.round()),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                // Tes: G7 (G-B-D-F) di mode Full
                c.held..clear()..addAll([43, 47, 50, 53]);
                c.setMode(ChordMode.fullFinger);
              },
              child: const Text('Tes chord G7 → Fill-in'),
            ),
          ]),
        ),
      );
}
