import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../constants/colors.dart';
import '../models/deezer_models.dart';
import '../services/deezer_service.dart';
import 'player_screen.dart';

class PlaylistScreen extends StatefulWidget {
  final DeezerPlaylist playlist;
  final AudioPlayer player;
  final Future<void> Function(List<DeezerTrack>, int)? onPlayQueue;
  final VoidCallback? onNext;
  final VoidCallback? onPrev;

  const PlaylistScreen({super.key, required this.playlist, required this.player, this.onPlayQueue, this.onNext, this.onPrev});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  bool _loading = true;
  String? _error;
  List<DeezerTrack> _tracks = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final items = await DeezerService.getPlaylistTracks(widget.playlist.id, limit: 50);
      setState(() { _tracks = items; _loading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _play(int index) async {
    final t = _tracks[index];
    try {
      if (widget.onPlayQueue != null) {
        await widget.onPlayQueue!(_tracks, index);
      } else {
        await widget.player.setUrl(t.previewUrl);
        await widget.player.play();
      }
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlayerScreen(track: t, player: widget.player, onNext: widget.onNext, onPrev: widget.onPrev),
        ),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.playlist;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.maroon,
        title: Text(p.title, style: const TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      backgroundColor: AppColors.cream,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16/9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(p.picture, fit: BoxFit.cover),
                Container(color: Colors.black26),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      p.title,
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _tracks.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 36),
                        Center(child: Text('No previewable tracks in this playlist', style: TextStyle(color: Colors.black54))),
                        SizedBox(height: 12),
                        Center(child: Text('Pull to refresh', style: TextStyle(color: Colors.black38, fontSize: 12))),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _tracks.length,
                      itemBuilder: (context, i) {
                        final t = _tracks[i];
                        return ListTile(
                          leading: Hero(
                            tag: t.id,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(t.albumArt, width: 56, height: 56, fit: BoxFit.cover),
                            ),
                          ),
                          title: Text(t.title),
                          subtitle: Text(t.artistName),
                          trailing: IconButton(
                            icon: const Icon(Icons.play_arrow),
                            onPressed: () => _play(i),
                          ),
                          onTap: () => _play(i),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
