import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/deezer_models.dart';
import '../models/user_playlist.dart';

class PlaylistsService {
  static final _sb = Supabase.instance.client;
  static String? _uid() => _sb.auth.currentUser?.id;

  static Stream<List<UserPlaylist>> streamPlaylists() {
    final uid = _uid();
    if (uid == null) return const Stream<List<UserPlaylist>>.empty();
    return _sb
        .from('playlists')
        .stream(primaryKey: ['id'])
        .map((rows) {
          final mine = rows.where((d) => (d['user_id'] ?? '') == uid).toList()
            ..sort((a, b) => (b['created_at'] ?? '').toString().compareTo((a['created_at'] ?? '').toString()));
          return mine.map((d) => UserPlaylist(id: (d['id'] ?? '').toString(), title: (d['name'] ?? d['title'] ?? 'Untitled').toString())).toList();
        });
  }

  static Future<String> createPlaylist(String title) async {
    final uid = _uid();
    if (uid == null) throw Exception('Not signed in');
    final res = await _sb.from('playlists').insert({
      'user_id': uid,
      'name': title,
    }).select('id').single();
    return (res['id'] ?? '').toString();
  }

  static Stream<List<DeezerTrack>> streamPlaylistTracks(String playlistId) {
    return _sb
        .from('playlist_songs')
        .stream(primaryKey: ['playlist_id', 'song_id'])
        .asyncMap((rows) async {
          final mine = rows.where((e) => (e['playlist_id'] ?? '').toString() == playlistId).toList()
            ..sort((a, b) => (b['added_at'] ?? '').toString().compareTo((a['added_at'] ?? '').toString()));
          final ids = mine.map((e) => (e['song_id'] ?? '').toString()).where((id) => id.isNotEmpty).toList();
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

  static Future<void> addTrack(String playlistId, DeezerTrack t) async {
    final uid = _uid();
    if (uid == null) throw Exception('Not signed in');
    await _sb.from('songs').upsert({
      'id': t.id,
      'title': t.title,
      'artist': t.artistName,
      'cover_url': t.albumArt,
      'audio_url': t.previewUrl,
    });
    await _sb.from('playlist_songs').upsert({
      'playlist_id': playlistId,
      'song_id': t.id,
    }, onConflict: 'playlist_id,song_id');
  }

  static Future<void> removeTrack(String playlistId, String trackId) async {
    await _sb.from('playlist_songs').delete().match({'playlist_id': playlistId, 'song_id': trackId});
  }
}
