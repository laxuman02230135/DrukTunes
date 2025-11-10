import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../constants/colors.dart';
import '../models/deezer_models.dart';
import '../services/deezer_service.dart';
import 'search_screen.dart';
import 'player_screen.dart';

class ExploreScreen extends StatefulWidget {
  final AudioPlayer player;
  final Future<void> Function(List<DeezerTrack>, int) onPlayQueue;
  final VoidCallback? onNext;
  final VoidCallback? onPrev;
  const ExploreScreen({super.key, required this.player, required this.onPlayQueue, this.onNext, this.onPrev});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  bool _loading = true;
  String? _error;
  List<DeezerTrack> _top = [];
  List<DeezerGenre> _genres = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final top = await DeezerService.getTrendingTracks(limit: 30);
      final genres = await DeezerService.getGenres(limit: 20);
      setState(() { _top = top; _genres = genres; _loading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.maroon,
        title: const Text('Explore', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            if (_loading) const LinearProgressIndicator(),
            if (_error != null) Padding(padding: const EdgeInsets.all(8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
            const SizedBox(height: 8),
            Text('Genres', style: TextStyle(fontSize: 20, color: AppColors.maroon, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _genres.length,
                itemBuilder: (context, i) {
                  final g = _genres[i];
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SearchScreen(player: widget.player, onPlayQueue: widget.onPlayQueue, onNext: widget.onNext, onPrev: widget.onPrev, initialQuery: g.name),
                        ),
                      );
                    },
                    child: Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        image: DecorationImage(image: NetworkImage(g.picture), fit: BoxFit.cover, colorFilter: const ColorFilter.mode(Colors.black26, BlendMode.darken)),
                      ),
                      alignment: Alignment.bottomLeft,
                      padding: const EdgeInsets.all(10),
                      child: Text(g.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            Text('Top Charts', style: TextStyle(fontSize: 20, color: AppColors.maroon, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ..._top.asMap().entries.map((e) {
              final index = e.key;
              final t = e.value;
              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 4,
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(t.albumArt, width: 56, height: 56, fit: BoxFit.cover),
                  ),
                  title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(t.artistName, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    icon: const Icon(Icons.play_arrow),
                    onPressed: () async {
                      await widget.onPlayQueue(_top, index);
                      if (!mounted) return;
                      Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(track: t, player: widget.player, onNext: widget.onNext, onPrev: widget.onPrev)));
                    },
                  ),
                  onTap: () async {
                    await widget.onPlayQueue(_top, index);
                    if (!mounted) return;
                    Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(track: t, player: widget.player, onNext: widget.onNext, onPrev: widget.onPrev)));
                  },
                ),
              );
            }).toList(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
