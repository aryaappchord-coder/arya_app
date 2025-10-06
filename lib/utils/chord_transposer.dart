class ChordTransposer {
  static const List<String> _sharp = [
    'C','C#','D','D#','E','F','F#','G','G#','A','A#','B'
  ];
  static const Map<String, int> _index = {
    'C':0, 'B#':0,
    'C#':1, 'Db':1,
    'D':2,
    'D#':3, 'Eb':3,
    'E':4, 'Fb':4,
    'F':5, 'E#':5,
    'F#':6, 'Gb':6,
    'G':7,
    'G#':8, 'Ab':8,
    'A':9,
    'A#':10, 'Bb':10,
    'B':11, 'Cb':11,
  };

  static String _transposeRoot(String root, int semi) {
    final idx = _index[root];
    if (idx == null) return root;
    var n = (idx + semi) % 12;
    if (n < 0) n += 12;
    return _sharp[n];
  }

  // D/F# gibi slash akorlar
  static String transposeChord(String chord, int semi) {
    return chord.split('/').map((part) {
      final m = RegExp(r'^([A-G][b#]?)(.*)$').firstMatch(part.trim());
      if (m == null) return part;
      final root = m.group(1)!;
      final rest = m.group(2)!;
      return '${_transposeRoot(root, semi)}$rest';
    }).join('/');
  }

  // ChordPro formatı: [Am]Güneş doğar...
  static String transposeChordPro(String text, int semi) {
    if (semi == 0) return text;
    return text.replaceAllMapped(RegExp(r'\[([^\]]+)\]'), (m) {
      final ch = m.group(1)!;
      return '[${transposeChord(ch, semi)}]';
    });
  }
}
