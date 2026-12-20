import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'chord_engine.dart';

class OrgController extends ChangeNotifier {
  final _midi = MidiCommand();
  StreamSubscription? _midiSub, _overlaySub;

  ChordMode mode = ChordMode.singleFinger;
  Chord? chord;
  final Set<int> held = {};
  List<MidiDevice> devices = [];
  MidiDevice? connected;

  /// Nada >= split dianggap melodi (diabaikan). Default 60 (C4).
  int splitNote = 60;

  /// Output fill-in: dikirim sebagai Note On ke ORG (map di pengaturan ORG / MIDI learn).
  int fillChannel = 0;
  int fillNote = 36;
  int fillCount = 0;
  bool overlayOn = false;

  Future<void> init() async {
    await refreshDevices();
    _midiSub = _midi.onMidiDataReceived?.listen((p) => _parse(p.data));
    _midi.onMidiSetupChanged?.listen((_) => refreshDevices());
    // perintah dari overlay (ganti mode / matikan)
    _overlaySub = FlutterOverlayWindow.overlayListener.listen((d) {
      if (d is Map && d['cmd'] == 'mode') setMode(ChordMode.values[d['value'] as int]);
    });
  }

  Future<void> refreshDevices() async {
    devices = await _midi.devices ?? [];
    notifyListeners();
  }

  Future<void> connect(MidiDevice d) async {
    if (connected != null) _midi.disconnectDevice(connected!);
    await _midi.connectToDevice(d);
    connected = d;
    notifyListeners();
  }

  void setMode(ChordMode m) {
    mode = m;
    if (m == ChordMode.off) held.clear();
    _recalc();
    _push();
    notifyListeners();
  }

  // ---- MIDI parsing (bisa berisi beberapa pesan dalam satu paket) ----
  void _parse(Uint8List d) {
    for (var i = 0; i + 2 < d.length; i += 3) {
      final st = d[i] & 0xF0, n = d[i + 1], v = d[i + 2];
      if (st == 0x90 && v > 0) {
        noteOn(n);
      } else if (st == 0x80 || (st == 0x90 && v == 0)) {
        noteOff(n);
      }
    }
  }

  void noteOn(int n) {
    if (n >= splitNote) return;
    held.add(n);
    _recalc();
  }

  void noteOff(int n) {
    held.remove(n);
    // chord tetap bertahan sampai ada chord baru (seperti auto-accompaniment)
    if (held.isNotEmpty) _recalc();
  }

  void _recalc() {
    final c = ChordEngine.detect(held, mode);
    if (c == null || c == chord) return;
    final wasSeventh = chord?.isSeventh ?? false;
    chord = c;
    if (c.isSeventh && !wasSeventh) triggerFill();
    _push();
    notifyListeners();
  }

  /// Chord 7 -> Fill-in
  void triggerFill() {
    fillCount++;
    _send([0x90 | fillChannel, fillNote, 100]);
    Timer(const Duration(milliseconds: 120), () => _send([0x80 | fillChannel, fillNote, 0]));
  }

  void _send(List<int> bytes) {
    try { _midi.sendData(Uint8List.fromList(bytes)); } catch (_) {}
  }

  // ---- overlay ----
  Future<void> toggleOverlay() async {
    if (overlayOn) {
      await FlutterOverlayWindow.closeOverlay();
      overlayOn = false;
    } else {
      if (!await FlutterOverlayWindow.isPermissionGranted()) {
        await FlutterOverlayWindow.requestPermission();
        if (!await FlutterOverlayWindow.isPermissionGranted()) return;
      }
      await FlutterOverlayWindow.showOverlay(
        height: 260, width: 520, enableDrag: true,
        alignment: OverlayAlignment.topCenter,
        flag: OverlayFlag.defaultFlag,
        overlayTitle: 'ORG SERIES', overlayContent: 'Chord aktif',
      );
      overlayOn = true;
      _push();
    }
    notifyListeners();
  }

  void _push() {
    if (!overlayOn) return;
    FlutterOverlayWindow.shareData({
      'chord': chord?.name ?? '-',
      'mode': mode.index,
      'fill': fillCount,
    });
  }

  @override
  void dispose() {
    _midiSub?.cancel();
    _overlaySub?.cancel();
    super.dispose();
  }
}
