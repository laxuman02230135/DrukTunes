import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/deezer_models.dart';

class HistoryService {
  static final _sb = Supabase.instance.client;
  static String? _uid() => _sb.auth.currentUser?.id;

  static Future<void> recordPlay(DeezerTrack t) async {
    final uid = _uid();
    if (uid == null) return;
    await _sb.from('songs').upsert({
      'id': t.id,
      'title': t.title,
      'artist': t.artistName,
      'cover_url': t.albumArt,
      'audio_url': t.previewUrl,
    });
    await _sb.from('history').insert({
      'user_id': uid,
      'song_id': t.id,
    });
  }

  static Stream<List<DeezerTrack>> stream({int limit = 50}) {
    final uid = _uid();
    if (uid == null) return const Stream<List<DeezerTrack>>.empty();
    return _sb
        .from('history')
        .stream(primaryKey: ['id'])
        .asyncMap((rows) async {
          // filter rows for current user and sort by played_at desc, then limit
          final myRows = rows
              .where((e) => (e['user_id'] ?? '') == uid)
              .toList()
            ..sort((a, b) => (b['played_at'] ?? '').toString().compareTo((a['played_at'] ?? '').toString()));
          final limited = myRows.take(limit).toList();
          final ids = limited.map((e) => (e['song_id'] ?? '').toString()).where((id) => id.isNotEmpty).toList();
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
