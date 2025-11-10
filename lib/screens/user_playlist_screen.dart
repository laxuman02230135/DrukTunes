import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../constants/colors.dart';
import '../models/deezer_models.dart';
import '../models/user_playlist.dart';
import '../services/deezer_service.dart';
import '../services/playlists_service.dart';
import 'player_screen.dart';

class UserPlaylistScreen extends StatefulWidget {
  final UserPlaylist playlist;
  final AudioPlayer player;
  final Future<void> Function(List<DeezerTrack>, int) onPlayQueue;
  final VoidCallback? onNext;
  final VoidCallback? onPrev;

  const UserPlaylistScreen({super.key, required this.playlist, required this.player, required this.onPlayQueue, this.onNext, this.onPrev});

  @override
  State<UserPlaylistScreen> createState() => _UserPlaylistScreenState();
}

class _UserPlaylistScreenState extends State<UserPlaylistScreen> {
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;
  List<DeezerTrack> _results = [];
  bool _searching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _doSearch(v));
  }

  Future<void> _doSearch(String q) async {
    final query = q.trim();
    if (query.isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final res = await DeezerService.searchTracks(query, limit: 15);
      setState(() => _results = res);
    } catch (_) {
      // ignore
    } finally {
      setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.playlist;
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.maroon,
        title: Text(p.title, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _search,
              onChanged: _onChanged,
              decoration: InputDecoration(
                hintText: 'Search songs to add',
                suffixIcon: _searching ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))) : const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
          if (_results.isNotEmpty)
            SizedBox(
              height: 180,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _results.length,
                itemBuilder: (context, i) {
                  final t = _results[i];
                  return Container(
                    width: 150,
                    margin: const EdgeInsets.only(left: 12, right: 6, top: 8, bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(t.albumArt, width: 150, height: 120, fit: BoxFit.cover),
                        ),
                        const SizedBox(height: 6),
                        Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Row(
                          children: [
                            Expanded(child: Text(t.artistName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black54))),
                            IconButton(
                              icon: const Icon(Icons.add_circle, color: Colors.green),
                              onPressed: () async {
                                await PlaylistsService.addTrack(p.id, t);
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to playlist')));
                              },
                            ),
                          ],
                        )
                      ],
                    ),
                  );
                },
              ),
            ),
          Expanded(
            child: StreamBuilder<List<DeezerTrack>>(
              stream: PlaylistsService.streamPlaylistTracks(p.id),
              builder: (context, snap) {
                final tracks = snap.data ?? [];
                if (tracks.isEmpty) {
                  return const Center(child: Text('No tracks in this playlist'));
                }
                return ListView.builder(
                  itemCount: tracks.length,
                  itemBuilder: (context, i) {
                    final t = tracks[i];
                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(t.albumArt, width: 56, height: 56, fit: BoxFit.cover),
                        ),
                        title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(t.artistName, maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => PlaylistsService.removeTrack(p.id, t.id),
                        ),
                        onTap: () async {
                          await widget.onPlayQueue(tracks, i);
                          if (!mounted) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PlayerScreen(track: t, player: widget.player, onNext: widget.onNext, onPrev: widget.onPrev),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
