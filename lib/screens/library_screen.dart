import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../constants/colors.dart';
import '../models/deezer_models.dart';
import '../models/user_playlist.dart';
import '../services/like_service.dart';
import '../services/history_service.dart';
import '../services/playlists_service.dart';
import 'player_screen.dart';
import 'user_playlist_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_screen.dart';

class LibraryScreen extends StatefulWidget {
  final AudioPlayer player;
  final Future<void> Function(List<DeezerTrack>, int) onPlayQueue;
  final VoidCallback? onNext;
  final VoidCallback? onPrev;

  const LibraryScreen({super.key, required this.player, required this.onPlayQueue, this.onNext, this.onPrev});

  @override
  _LibraryScreenState createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('Library'),
        backgroundColor: AppColors.maroon,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.deepOrange,
          unselectedLabelColor: Colors.white70,
          indicatorColor: AppColors.gold,
          tabs: const [
            Tab(text: 'Liked Songs'),
            Tab(text: 'My Playlists'),
            Tab(text: 'Recent Plays'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLikedTab(),
          _buildPlaylistsTab(),
          _buildHistoryTab(),
        ],
      ),
    );
  }

  Widget _buildLikedTab() {
    return StreamBuilder<List<DeezerTrack>>(
      stream: LikeService.likedTracksStream(),
      builder: (context, snap) {
        final items = snap.data ?? [];
        if (items.isEmpty) {
          return const Center(child: Text('No liked songs yet'));
        }
        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (context, i) {
            final t = items[i];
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
                  icon: const Icon(Icons.favorite, color: Colors.redAccent),
                  onPressed: () async {
                    try {
                      await LikeService.unlike(t.id);
                    } catch (e) {
                      if (!mounted) return;
                      if (Supabase.instance.client.auth.currentUser == null) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please sign in to manage likes.')));
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }
                  },
                ),
                onTap: () async {
                  await widget.onPlayQueue(items, i);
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
    );
  }

  Widget _buildPlaylistsTab() {
    return Column(
      children: [
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () async {
                final title = await showDialog<String>(
                  context: context,
                  builder: (_) {
                    final c = TextEditingController();
                    return AlertDialog(
                      title: const Text('New playlist'),
                      content: TextField(
                        controller: c,
                        decoration: const InputDecoration(hintText: 'Playlist title'),
                      ),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                        TextButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('Create')),
                      ],
                    );
                  },
                );
                if (title != null && title.isNotEmpty) {
                  await PlaylistsService.createPlaylist(title);
                }
              },
              child: const Text('Create playlist'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<List<UserPlaylist>>(
            stream: PlaylistsService.streamPlaylists(),
            builder: (context, snap) {
              final pls = snap.data ?? [];
              if (pls.isEmpty) return const Center(child: Text('No playlists yet'));
              return ListView.builder(
                itemCount: pls.length,
                itemBuilder: (context, i) {
                  final p = pls[i];
                  return Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: AppColors.deepOrange, child: Text(p.title.isNotEmpty ? p.title[0].toUpperCase() : '?')),
                      title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => UserPlaylistScreen(
                              playlist: p,
                              player: widget.player,
                              onPlayQueue: widget.onPlayQueue,
                              onNext: widget.onNext,
                              onPrev: widget.onPrev,
                            ),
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
    );
  }

  Widget _buildHistoryTab() {
    return StreamBuilder<List<DeezerTrack>>(
      stream: HistoryService.stream(),
      builder: (context, snap) {
        final items = snap.data ?? [];
        if (items.isEmpty) return const Center(child: Text('No recent plays'));
        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (context, i) {
            final t = items[i];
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
                trailing: StreamBuilder<bool>(
                  stream: LikeService.likedStream(t.id),
                  builder: (context, s) {
                    final liked = s.data ?? false;
                    return IconButton(
                      icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? Colors.redAccent : Colors.grey),
                      onPressed: () async {
                        try {
                          if (liked) {
                            await LikeService.unlike(t.id);
                          } else {
                            await LikeService.like(t);
                          }
                        } catch (e) {
                          if (!mounted) return;
                          if (Supabase.instance.client.auth.currentUser == null) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please sign in to like tracks.')));
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                          }
                        }
                      },
                    );
                  },
                ),
                onTap: () async {
                  await widget.onPlayQueue(items, i);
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
    );
  }
}
