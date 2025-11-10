class DeezerTrack {
  final String id;
  final String title;
  final String artistName;
  final String albumArt;
  final String previewUrl;

  DeezerTrack({
    required this.id,
    required this.title,
    required this.artistName,
    required this.albumArt,
    required this.previewUrl,
  });

  factory DeezerTrack.fromJson(Map<String, dynamic> json) {
    final artist = json['artist'] as Map<String, dynamic>?;
    final album = json['album'] as Map<String, dynamic>?;
    final cover = (album?['cover_xl'] as String?) ?? (album?['cover_big'] as String?) ?? (album?['cover_medium'] as String?) ?? '';
    return DeezerTrack(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      artistName: (artist?['name'] ?? '').toString(),
      albumArt: cover,
      previewUrl: (json['preview'] ?? '').toString(),
    );
  }
}

class DeezerGenre {
  final String id;
  final String name;
  final String picture;

  DeezerGenre({required this.id, required this.name, required this.picture});

  factory DeezerGenre.fromJson(Map<String, dynamic> json) {
    final pic = (json['picture_xl'] as String?) ?? (json['picture_big'] as String?) ?? (json['picture_medium'] as String?) ?? '';
    return DeezerGenre(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      picture: pic,
    );
  }
}

class DeezerPlaylist {
  final String id;
  final String title;
  final String picture;

  DeezerPlaylist({
    required this.id,
    required this.title,
    required this.picture,
  });

  factory DeezerPlaylist.fromJson(Map<String, dynamic> json) {
    final pic = (json['picture_xl'] as String?) ?? (json['picture_big'] as String?) ?? (json['picture_medium'] as String?) ?? '';
    return DeezerPlaylist(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      picture: pic,
    );
  }
}
