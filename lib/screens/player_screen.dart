import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';
import '../constants/colors.dart';
import '../models/deezer_models.dart';
import '../services/like_service.dart';
import '../services/player_state.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_screen.dart';

class PlayerScreen extends StatefulWidget {
  final DeezerTrack track;
  final AudioPlayer player;
  final VoidCallback? onNext;
  final VoidCallback? onPrev;

  const PlayerScreen({super.key, required this.track, required this.player, this.onNext, this.onPrev});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PosData {
  final Duration position;
  final Duration buffered;
  final Duration duration;
  _PosData(this.position, this.buffered, this.duration);
}

class _PlayerScreenState extends State<PlayerScreen> {
  Stream<_PosData> get _pos$ => Rx.combineLatest3<Duration, Duration, Duration?, _PosData>(
        widget.player.positionStream,
        widget.player.bufferedPositionStream,
        widget.player.durationStream,
        (pos, buf, dur) => _PosData(pos, buf, dur ?? const Duration(seconds: 30)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.maroon,
        title: const Text('Now Playing', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          ValueListenableBuilder<DeezerTrack?>(
            valueListenable: PlayerStateBus.currentTrack,
            builder: (context, current, _) {
              final track = current ?? widget.track;
              return StreamBuilder<bool>(
                stream: LikeService.likedStream(track.id),
                builder: (context, snap) {
                  final liked = snap.data ?? false;
                  return IconButton(
                    tooltip: liked ? 'Unlike' : 'Like',
                    icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? AppColors.gold : Colors.white),
                    onPressed: () async {
                      try {
                        if (Supabase.instance.client.auth.currentUser == null) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please sign in to like tracks.')));
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                          return;
                        }
                        if (liked) {
                          await LikeService.unlike(track.id);
                        } else {
                          await LikeService.like(track);
                        }
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(e.toString())),
                        );
                      }
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ValueListenableBuilder<DeezerTrack?>(
            valueListenable: PlayerStateBus.currentTrack,
            builder: (context, current, _) {
              final t = current ?? widget.track;
              return Column(
                children: [
                  const SizedBox(height: 12),
                  Hero(
                    tag: t.id,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        t.albumArt,
                        width: double.infinity,
                        height: 320,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(t.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(t.artistName, style: TextStyle(color: Colors.grey.shade700, fontSize: 14)),
                  const SizedBox(height: 16),
              StreamBuilder<_PosData>(
                stream: _pos$,
                builder: (context, snapshot) {
                  final data = snapshot.data ?? _PosData(Duration.zero, Duration.zero, widget.player.duration ?? const Duration(seconds: 30));
                  final pos = data.position.inMilliseconds.toDouble();
                  final max = data.duration.inMilliseconds.toDouble();
                  final safeMax = max <= 0 ? 1.0 : max;
                  final value = pos.clamp(0.0, safeMax).toDouble();
                  return Column(
                    children: [
                      Slider(
                        min: 0.0,
                        max: safeMax,
                        value: value,
                        activeColor: AppColors.deepOrange,
                        onChanged: (v) => widget.player.seek(Duration(milliseconds: v.toInt())),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_fmt(data.position)),
                          Text(_fmt(data.duration)),
                        ],
                      ),
                    ],
                  );
                },
              ),
                  const SizedBox(height: 8),
              StreamBuilder<PlayerState>(
                stream: widget.player.playerStateStream,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing ?? false;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.skip_previous),
                        color: (widget.onPrev != null) ? AppColors.deepOrange : Colors.grey.shade400,
                        iconSize: 36,
                        onPressed: widget.onPrev,
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.replay_10),
                        iconSize: 36,
                        onPressed: () => _seekRelative(-10),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill),
                        color: AppColors.deepOrange,
                        iconSize: 56,
                        onPressed: () async {
                          if (widget.player.playing) {
                            await widget.player.pause();
                          } else {
                            await widget.player.play();
                          }
                        },
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.forward_10),
                        iconSize: 36,
                        onPressed: () => _seekRelative(10),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.skip_next),
                        color: (widget.onNext != null) ? AppColors.deepOrange : Colors.grey.shade400,
                        iconSize: 36,
                        onPressed: widget.onNext,
                      ),
                    ],
                  );
                },
              ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _seekRelative(int secs) async {
    final pos = await widget.player.position;
    final newPos = pos + Duration(seconds: secs);
    await widget.player.seek(newPos < Duration.zero ? Duration.zero : newPos);
  }
}
