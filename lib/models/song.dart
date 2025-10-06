class Song {
  final String id;
  final String title;
  final String artist;
  final String chordPro;
  final int popularitySeed;

  Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.chordPro,
    required this.popularitySeed,
  });

  factory Song.fromMap(String id, Map<String, dynamic> data) {
    return Song(
      id: id,
      title: (data['title'] ?? '') as String,
      artist: (data['artist'] ?? '') as String,
      chordPro: (data['chordPro'] ?? '') as String,
      popularitySeed: (data['popularitySeed'] ?? 0) as int,
    );
  }
}
