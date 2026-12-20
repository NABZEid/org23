const noteNames = ['C','C#','D','D#','E','F','F#','G','G#','A','A#','B'];
const _blackPcs = {1, 3, 6, 8, 10};

enum ChordMode { off, singleFinger, fullFinger }

class Chord {
  final int root; // pitch class 0-11
  final String quality; // '', 'm', '7', 'm7', 'maj7', 'dim', 'aug', 'sus4'
  const Chord(this.root, this.quality);

  /// Chord 7 = dominant 7th -> memicu fill-in
  bool get isSeventh => quality == '7';
  String get name => '${noteNames[root]}$quality';

  @override
  bool operator ==(Object o) => o is Chord && o.root == root && o.quality == quality;
  @override
  int get hashCode => Object.hash(root, quality);
}

const _templates = <String, Set<int>>{
  '': {0, 4, 7},
  'm': {0, 3, 7},
  '7': {0, 4, 7, 10},
  'm7': {0, 3, 7, 10},
  'maj7': {0, 4, 7, 11},
  'dim': {0, 3, 6},
  'aug': {0, 4, 8},
  'sus4': {0, 5, 7},
};

// 7 tanpa kuint (root, 3, b7) tetap dianggap chord 7
const _seventhNo5 = {0, 4, 10};

class ChordEngine {
  /// [notes] = nada MIDI yang ditekan di zona chord (kiri split).
  static Chord? detect(Set<int> notes, ChordMode mode) {
    if (notes.isEmpty || mode == ChordMode.off) return null;
    return mode == ChordMode.singleFinger ? _single(notes) : _full(notes);
  }

  /// 1 jari / chord 1 tangan (gaya Yamaha):
  ///  root                    -> Major
  ///  root + tuts hitam kiri   -> minor
  ///  root + tuts putih kiri   -> 7
  ///  root + putih + hitam kiri-> m7
  static Chord _single(Set<int> notes) {
    final sorted = notes.toList()..sort();
    final root = sorted.last % 12;
    final extras = sorted.sublist(0, sorted.length - 1).map((n) => n % 12);
    final hasBlack = extras.any(_blackPcs.contains);
    final hasWhite = extras.any((p) => !_blackPcs.contains(p));
    if (hasBlack && hasWhite) return Chord(root, 'm7');
    if (hasBlack) return Chord(root, 'm');
    if (hasWhite) return Chord(root, '7');
    return Chord(root, '');
  }

  /// Full / multi-finger: analisa seluruh nada yang ditekan.
  static Chord? _full(Set<int> notes) {
    final sorted = notes.toList()..sort();
    final pcs = sorted.map((n) => n % 12).toSet();
    if (pcs.length == 1) return Chord(pcs.first, '');
    // coba bass dulu sebagai root, lalu nada lain
    final candidates = <int>[sorted.first % 12, ...pcs.where((p) => p != sorted.first % 12)];
    for (final r in candidates) {
      final rel = pcs.map((p) => (p - r + 12) % 12).toSet();
      for (final e in _templates.entries) {
        if (_same(rel, e.value)) return Chord(r, e.key);
      }
      if (_same(rel, _seventhNo5)) return Chord(r, '7');
    }
    return null;
  }

  static bool _same(Set<int> a, Set<int> b) => a.length == b.length && a.containsAll(b);
}
