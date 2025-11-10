import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/deezer_models.dart';

class LikeService {
  static final _sb = Supabase.instance.client;

  static String? _uid() => _sb.auth.currentUser?.id;

  static Future<void> like(DeezerTrack t) async {
    final uid = _uid();
    if (uid == null) throw Exception('Please sign in to like tracks.');

    await _sb.from('songs').upsert({
      'id': t.id,
      'title': t.title,
      'artist': t.artistName,
      'cover_url': t.albumArt,
      'audio_url': t.previewUrl,
    });

    await _sb.from('likes').upsert({
      'user_id': uid,
      'song_id': t.id,
    }, onConflict: 'user_id,song_id');
  }

  static Future<void> unlike(String trackId) async {
    final uid = _uid();
    if (uid == null) throw Exception('Please sign in to unlike tracks.');
    await _sb.from('likes').delete().match({'user_id': uid, 'song_id': trackId});
  }

  static Stream<bool> likedStream(String trackId) {
    final uid = _uid();
    if (uid == null) return const Stream<bool>.empty();
    return _sb
        .from('likes')
        .stream(primaryKey: ['id'])
        .map((rows) => rows.any((r) => (r['user_id'] ?? '') == uid && (r['song_id'] ?? '').toString() == trackId));
  }

  static Stream<List<DeezerTrack>> likedTracksStream() {
    final uid = _uid();
    if (uid == null) return const Stream<List<DeezerTrack>>.empty();
    return _sb
        .from('likes')
        .stream(primaryKey: ['id'])
        .asyncMap((likes) async {
          final myLikes = likes.where((e) => (e['user_id'] ?? '') == uid).toList()
            ..sort((a, b) => (b['created_at'] ?? '').toString().compareTo((a['created_at'] ?? '').toString()));
          final ids = myLikes.map((e) => (e['song_id'] ?? '').toString()).where((id) => id.isNotEmpty).toList();
          if (ids.isEmpty) return <DeezerTrack>[];
          final songs = await _sb
              .from('songs')
              .select('id,title,artist,cover_url,audio_url')
              .inFilter('id', ids);
          final byId = {for (final s in songs) (s['id'] ?? '').toString(): s};
          final list = <DeezerTrack>[];
          for (final id in ids) {
            final s = byId[id];
            if (s != null) {
              list.add(DeezerTrack(
                id: (s['id'] ?? '').toString(),
                title: (s['title'] ?? '').toString(),
                artistName: (s['artist'] ?? '').toString(),
                albumArt: (s['cover_url'] ?? '').toString(),
                previewUrl: (s['audio_url'] ?? '').toString(),
              ));
            }
          }
          return list;
        });
  }
}
