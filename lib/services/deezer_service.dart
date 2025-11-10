import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/deezer_models.dart';

class DeezerService {
  static const String _baseUrl = 'https://api.deezer.com';

  static Future<List<DeezerTrack>> getTrendingTracks({int limit = 20}) async {
    int requestLimit = limit * 3;
    if (requestLimit < 20) requestLimit = 20;
    if (requestLimit > 100) requestLimit = 100;

    final uri = Uri.parse('$_baseUrl/chart/0/tracks?limit=$requestLimit');
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      List<DeezerTrack> list = (body['data'] as List<dynamic>)
          .map((e) => DeezerTrack.fromJson(e as Map<String, dynamic>))
          .where((t) => t.previewUrl.isNotEmpty)
          .toList();
      if (list.isEmpty) {
        list = await searchTracks('the', limit: limit);
      }
      if (list.length > limit) {
        list = list.take(limit).toList();
      }
      return list;
    }
    throw Exception('Failed to load trending tracks');
  }

  static Future<List<DeezerPlaylist>> getFeaturedPlaylists({int limit = 10}) async {
    final uri = Uri.parse('$_baseUrl/chart/0/playlists?limit=$limit');
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final list = (body['data'] as List<dynamic>)
          .map((e) => DeezerPlaylist.fromJson(e as Map<String, dynamic>))
          .toList();
      return list;
    }
    throw Exception('Failed to load playlists');
  }

  static Future<List<DeezerGenre>> getGenres({int limit = 30}) async {
    final uri = Uri.parse('$_baseUrl/genre');
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      var list = (body['data'] as List<dynamic>)
          .map((e) => DeezerGenre.fromJson(e as Map<String, dynamic>))
          .where((g) => g.id != '0')
          .toList();
      if (list.length > limit) list = list.take(limit).toList();
      return list;
    }
    throw Exception('Failed to load genres');
  }

  static Future<List<DeezerTrack>> getPlaylistTracks(String playlistId, {int limit = 50}) async {
    final uri = Uri.parse('$_baseUrl/playlist/$playlistId/tracks?limit=$limit');
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final list = (body['data'] as List<dynamic>)
          .map((e) => DeezerTrack.fromJson(e as Map<String, dynamic>))
          .where((t) => t.previewUrl.isNotEmpty)
          .toList();
      return list;
    }
    throw Exception('Failed to load playlist tracks');
  }

  static Future<List<DeezerTrack>> searchTracks(String query, {int limit = 20}) async {
    final uri = Uri.parse('$_baseUrl/search?q=${Uri.encodeQueryComponent(query)}&limit=$limit');
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final list = (body['data'] as List<dynamic>)
          .map((e) => DeezerTrack.fromJson(e as Map<String, dynamic>))
          .where((t) => t.previewUrl.isNotEmpty)
          .toList();
      return list;
    }
    throw Exception('Search failed');
  }

  // Optional: recommendations based on a track (similar songs)
  static Future<List<DeezerTrack>> getTrackRadio(String trackId, {int limit = 20}) async {
    final uri = Uri.parse('$_baseUrl/track/$trackId/radio?limit=$limit');
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as List<dynamic>;
      final list = body
          .map((e) => DeezerTrack.fromJson(e as Map<String, dynamic>))
          .where((t) => t.previewUrl.isNotEmpty)
          .toList();
      return list;
    }
    throw Exception('Track radio failed');
  }

  // Optional: recommendations based on an artist
  static Future<List<DeezerTrack>> getArtistRadio(String artistId, {int limit = 20}) async {
    final uri = Uri.parse('$_baseUrl/artist/$artistId/radio?limit=$limit');
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as List<dynamic>;
      final list = body
          .map((e) => DeezerTrack.fromJson(e as Map<String, dynamic>))
          .where((t) => t.previewUrl.isNotEmpty)
          .toList();
      return list;
    }
    throw Exception('Artist radio failed');
  }
}
