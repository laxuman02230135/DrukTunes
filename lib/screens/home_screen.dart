import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import 'profile_screen.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import 'package:rxdart/rxdart.dart';
import '../services/deezer_service.dart';
import '../models/deezer_models.dart';
import 'player_screen.dart';
import 'playlist_screen.dart';
import 'search_screen.dart';
import 'explore_screen.dart';
import 'upload_screen.dart';
import 'library_screen.dart';
import '../services/history_service.dart';
import '../services/player_state.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class PositionData {
  final Duration position;
  final Duration bufferedPosition;
  final Duration duration;
  PositionData(this.position, this.bufferedPosition, this.duration);
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  List<DeezerPlaylist> _featuredPlaylists = [];
  List<DeezerTrack> _trending = [];
  List<DeezerTrack> _forYou = [];
  List<DeezerTrack> _myUploads = [];
  List<DeezerTrack> _queue = [];
  int _queueIndex = -1;
  bool _loading = true;
  String? _error;
  final AudioPlayer _player = AudioPlayer();
  DeezerTrack? _currentTrack;
  late final AnimationController _artController;
  StreamSubscription<PlayerState>? _playerStateSub;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });

    // Handle navigation for each tab
    switch (index) {
      case 0:
        // Home - stay on current screen
        break;
      case 1:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ExploreScreen(player: _player, onPlayQueue: _playQueue, onNext: _next, onPrev: _prev),
          ),
        );
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => UploadScreen(),
          ),
        ).then((_) => _loadMyUploads());
        break;
      case 3:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LibraryScreen(player: _player, onPlayQueue: _playQueue, onNext: _next, onPrev: _prev),
          ),
        );
        break;
      case 4:
        // Profile
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ProfileScreen()),
        );
        break;
    }
  }

  @override
  void initState() {
    super.initState();
    _artController = AnimationController(vsync: this, duration: const Duration(seconds: 12));
    _initAudio();
    _loadData();
    _playerStateSub = _player.playerStateStream.listen((state) {
      if (state.playing) {
        _artController.repeat();
      } else {
        _artController.stop();
      }
    });
  }

  Future<void> _initAudio() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final playlists = await DeezerService.getFeaturedPlaylists(limit: 10);
      final tracks = await DeezerService.getTrendingTracks(limit: 20);
      setState(() {
        _featuredPlaylists = playlists;
        _trending = tracks;
        _loading = false;
      });
      _loadRecommendations();
      await _loadMyUploads();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadRecommendations() async {
    if (_trending.isEmpty) return;
    try {
      final recs = await DeezerService.getTrackRadio(_trending.first.id, limit: 20);
      setState(() => _forYou = recs);
    } catch (_) {}
  }

  Future<void> _loadMyUploads() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      if (!mounted) return;
      setState(() => _myUploads = []);
      return;
    }
    try {
      final rows = await Supabase.instance.client
          .from('songs')
          .select('id,title,artist,cover_url,audio_url')
          .eq('uploaded_by', uid);
      final list = <DeezerTrack>[];
      for (final s in rows) {
        list.add(
          DeezerTrack(
            id: (s['id'] ?? '').toString(),
            title: (s['title'] ?? '').toString(),
            artistName: (s['artist'] ?? '').toString(),
            albumArt: (s['cover_url'] ?? '').toString(),
            previewUrl: (s['audio_url'] ?? '').toString(),
          ),
        );
      }
      if (!mounted) return;
      setState(() => _myUploads = list);
    } catch (_) {
      if (!mounted) return;
      setState(() => _myUploads = []);
    }
  }

  String _storagePathFromPublicUrl(String url, {String expectedBucket = 'music'}) {
    try {
      final marker = '/object/public/';
      final idx = url.indexOf(marker);
      if (idx == -1) return '';
      final after = url.substring(idx + marker.length); // e.g. music/covers/uid/file.jpg
      final slash = after.indexOf('/');
      if (slash == -1) return '';
      final bucket = after.substring(0, slash);
      final path = after.substring(slash + 1);
      if (expectedBucket.isNotEmpty && bucket != expectedBucket) return '';
      return path;
    } catch (_) {
      return '';
    }
  }

  Future<void> _deleteUpload(DeezerTrack t) async {
    try {
      final sb = Supabase.instance.client;
      final coverPath = _storagePathFromPublicUrl(t.albumArt);
      final audioPath = _storagePathFromPublicUrl(t.previewUrl);
      final toRemove = <String>[];
      if (coverPath.isNotEmpty) toRemove.add(coverPath);
      if (audioPath.isNotEmpty) toRemove.add(audioPath);
      if (toRemove.isNotEmpty) {
        await sb.storage.from('music').remove(toRemove);
      }
      await sb.from('songs').delete().eq('id', t.id);
      await _loadMyUploads();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  Future<void> _confirmDeleteUpload(DeezerTrack t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete song?'),
        content: const Text('This will permanently remove the song and its files.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await _deleteUpload(t);
    }
  }

  Future<void> _playTrack(DeezerTrack track) async {
    try {
      await _player.setUrl(track.previewUrl);
      setState(() {
        _currentTrack = track;
      });
      PlayerStateBus.currentTrack.value = track;
      await _player.play();
      await HistoryService.recordPlay(track);
    } catch (_) {}
  }

  Future<void> _playQueue(List<DeezerTrack> queue, int startIndex) async {
    final filtered = queue.where((t) => t.previewUrl.isNotEmpty).toList();
    if (filtered.isEmpty) return;
    if (startIndex < 0 || startIndex >= filtered.length) startIndex = 0;
    _queue = filtered;
    _queueIndex = startIndex;
    await _playTrack(_queue[_queueIndex]);
  }

  Future<void> _next() async {
    if (_queue.isEmpty) return;
    if (_queueIndex < _queue.length - 1) {
      _queueIndex++;
      await _playTrack(_queue[_queueIndex]);
    }
  }

  Future<void> _prev() async {
    if (_queue.isEmpty) return;
    if (_queueIndex > 0) {
      _queueIndex--;
      await _playTrack(_queue[_queueIndex]);
    }
  }

  @override
  void dispose() {
    _playerStateSub?.cancel();
    _artController.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.maroon,
        elevation: 4,
        title: Text('DrukTunes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SearchScreen(player: _player, onPlayQueue: _playQueue, onNext: _next, onPrev: _prev),
                ),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_loading) LinearProgressIndicator(),
            if (_error != null) Padding(
              padding: EdgeInsets.only(top: 8, bottom: 8),
              child: Text(_error!, style: TextStyle(color: Colors.red)),
            ),
            // Featured artists/playlists horizontal scroll
            Text(
              'Featured',
              style: TextStyle(
                fontSize: 20,
                color: AppColors.maroon,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 12),
            SizedBox(
              height: 140,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _featuredPlaylists.length,
                itemBuilder: (context, index) {
                  final p = _featuredPlaylists[index];
                  return FeaturedCard(
                    name: p.title,
                    imageUrl: p.picture,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PlaylistScreen(playlist: p, player: _player, onPlayQueue: _playQueue, onNext: _next, onPrev: _prev),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            SizedBox(height: 24),

            if (_forYou.isNotEmpty) ...[
              Text(
                'For You',
                style: TextStyle(
                  fontSize: 20,
                  color: AppColors.maroon,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 12),
              SizedBox(
                height: 190,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _forYou.length,
                  itemBuilder: (context, index) {
                    final t = _forYou[index];
                    return GestureDetector(
                      onTap: () async {
                        await _playQueue(_forYou, index);
                        if (!mounted) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PlayerScreen(track: t, player: _player, onNext: _next, onPrev: _prev),
                          ),
                        );
                      },
                      child: Container(
                        width: 150,
                        margin: const EdgeInsets.only(right: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Hero(
                              tag: t.id,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(t.albumArt, width: 150, height: 150, fit: BoxFit.cover),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(t.artistName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade700)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 24),
            ],

            if (_myUploads.isNotEmpty) ...[
              Text(
                'My Uploads',
                style: TextStyle(
                  fontSize: 20,
                  color: AppColors.maroon,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 12),
              SizedBox(
                height: 190,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _myUploads.length,
                  itemBuilder: (context, index) {
                    final t = _myUploads[index];
                    return GestureDetector(
                      onTap: () async {
                        await _playQueue(_myUploads, index);
                        if (!mounted) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PlayerScreen(track: t, player: _player, onNext: _next, onPrev: _prev),
                          ),
                        );
                      },
                      onLongPress: () => _confirmDeleteUpload(t),
                      child: Container(
                        width: 150,
                        margin: const EdgeInsets.only(right: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(t.albumArt, width: 150, height: 150, fit: BoxFit.cover),
                            ),
                            const SizedBox(height: 8),
                            Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(t.artistName.isEmpty ? 'You' : t.artistName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade700)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 24),
            ],

            // Trending songs list
            Text(
              'Trending Songs',
              style: TextStyle(
                fontSize: 20,
                color: AppColors.maroon,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _loadData,
                      child: _trending.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(height: 48),
                                Icon(Icons.music_off, size: 48, color: Colors.black26),
                                SizedBox(height: 12),
                                Center(
                                  child: Text(
                                    'No trending tracks available right now',
                                    style: TextStyle(color: Colors.black54),
                                  ),
                                ),
                                SizedBox(height: 8),
                                Center(
                                  child: Text(
                                    'Pull down to refresh',
                                    style: TextStyle(color: Colors.black38, fontSize: 12),
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: _trending.length,
                              itemBuilder: (context, index) {
                                final song = _trending[index];
                                return TrendingSongTile(
                                  title: song.title,
                                  artist: song.artistName,
                                  albumArtUrl: song.albumArt,
                                  heroTag: song.id,
                                  onPlay: () async {
                                    await _playQueue(_trending, index);
                                    if (!mounted) return;
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PlayerScreen(track: song, player: _player, onNext: _next, onPrev: _prev),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),

      bottomSheet: _currentTrack != null ? _buildNowPlayingBar() : null,
      // Bottom navigation bar - neumorphic/glassmorphism style
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.8),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: AppColors.maroon.withOpacity(0.1),
              offset: Offset(0, -4),
              blurRadius: 12,
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: AppColors.deepOrange,
          unselectedItemColor: AppColors.maroon.withOpacity(0.6),
          type: BottomNavigationBarType.fixed,
          showSelectedLabels: true,
          showUnselectedLabels: false,
          items: [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.search),
              label: 'Explore',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.upload_file),
              label: 'Upload',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.library_music_outlined),
              label: 'Library',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Stream<PositionData> get _positionDataStream => Rx.combineLatest3<Duration, Duration, Duration?, PositionData>(
        _player.positionStream,
        _player.bufferedPositionStream,
        _player.durationStream,
        (position, buffered, duration) => PositionData(
          position,
          buffered,
          duration ?? const Duration(seconds: 30),
        ),
      );

  Widget _buildNowPlayingBar() {
    final track = _currentTrack!;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: [
          BoxShadow(
            color: AppColors.maroon.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                AnimatedBuilder(
                  animation: _artController,
                  builder: (context, child) {
                    return Transform.rotate(
                      angle: _artController.value * 6.283185307179586,
                      child: child,
                    );
                  },
                  child: Hero(
                    tag: track.id,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        track.albumArt,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        track.artistName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.skip_previous, size: 28, color: _queueIndex > 0 ? AppColors.deepOrange : Colors.grey.shade400),
                  onPressed: _queueIndex > 0 ? _prev : null,
                ),
                StreamBuilder<PlayerState>(
                  stream: _player.playerStateStream,
                  builder: (context, snapshot) {
                    final playing = snapshot.data?.playing ?? false;
                    return IconButton(
                      icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill, size: 32, color: AppColors.deepOrange),
                      onPressed: () async {
                        if (_player.playing) {
                          await _player.pause();
                        } else {
                          await _player.play();
                        }
                      },
                    );
                  },
                ),
                IconButton(
                  icon: Icon(Icons.skip_next, size: 28, color: (_queue.isNotEmpty && _queueIndex < _queue.length - 1) ? AppColors.deepOrange : Colors.grey.shade400),
                  onPressed: (_queue.isNotEmpty && _queueIndex < _queue.length - 1) ? _next : null,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _player.stop();
                    setState(() => _currentTrack = null);
                    PlayerStateBus.currentTrack.value = null;
                  },
                )
              ],
            ),
            const SizedBox(height: 6),
            StreamBuilder<PositionData>(
              stream: _positionDataStream,
              builder: (context, snapshot) {
                final data = snapshot.data ?? PositionData(Duration.zero, Duration.zero, _player.duration ?? const Duration(seconds: 30));
                final positionMs = data.position.inMilliseconds.toDouble();
                final durationMs = data.duration.inMilliseconds.toDouble();
                final safeMax = durationMs <= 0 ? 1.0 : durationMs;
                final safeValue = positionMs.clamp(0.0, safeMax).toDouble();
                return SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2.5,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  ),
                  child: Slider(
                    min: 0.0,
                    max: safeMax,
                    value: safeValue,
                    activeColor: AppColors.deepOrange,
                    inactiveColor: Colors.black12,
                    onChanged: (v) => _player.seek(Duration(milliseconds: v.toInt())),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// Featured card widget with rounded edges and shadow
class FeaturedCard extends StatelessWidget {
  final String name;
  final String imageUrl;
  final VoidCallback? onTap;
  FeaturedCard({required this.name, required this.imageUrl, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140,
        margin: EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(color: Colors.grey.shade300, blurRadius: 10, offset: Offset(0, 5)),
          ],
          image: DecorationImage(
            image: NetworkImage(imageUrl),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(Colors.black26, BlendMode.darken),
          ),
        ),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              name,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
                shadows: [Shadow(color: Colors.black45, blurRadius: 4)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Trending song list tile
class TrendingSongTile extends StatelessWidget {
  final String title;
  final String artist;
  final String albumArtUrl;
  final VoidCallback onPlay;
  final String? heroTag;

  TrendingSongTile({required this.title, required this.artist, required this.albumArtUrl, required this.onPlay, this.heroTag});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 6,
      margin: EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: heroTag == null
              ? Image.network(albumArtUrl, width: 60, height: 60, fit: BoxFit.cover)
              : Hero(
                  tag: heroTag!,
                  child: Image.network(albumArtUrl, width: 60, height: 60, fit: BoxFit.cover),
                ),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(artist),
        onTap: onPlay,
        trailing: Container(
          decoration: BoxDecoration(
            color: AppColors.deepOrange,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(Icons.play_arrow, color: Colors.white),
            onPressed: onPlay,
          ),
        ),
      ),
    );
  }
}
