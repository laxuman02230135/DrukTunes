import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';
import '../constants/colors.dart';
import '../models/deezer_models.dart';
import '../services/deezer_service.dart';
import 'player_screen.dart';

class SearchScreen extends StatefulWidget {
  final AudioPlayer player;
  final Future<void> Function(List<DeezerTrack>, int)? onPlayQueue;
  final VoidCallback? onNext;
  final VoidCallback? onPrev;
  final String? initialQuery;
  const SearchScreen({super.key, required this.player, this.onPlayQueue, this.onNext, this.onPrev, this.initialQuery});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  List<DeezerTrack> _results = [];
  bool _loading = false;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _focus.requestFocus();
    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      final q = widget.initialQuery!.trim();
      _controller.text = q;
      WidgetsBinding.instance.addPostFrameCallback((_) => _search(q));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _search(value);
    });
  }

  Future<void> _search(String q) async {
    final query = q.trim();
    if (query.isEmpty) {
      setState(() {
        _results = [];
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await DeezerService.searchTracks(query);
      setState(() {
        _results = res;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _playAndOpen(int index) async {
    if (widget.onPlayQueue != null) {
      await widget.onPlayQueue!(_results, index);
    } else {
      final t = _results[index];
      await widget.player.setUrl(t.previewUrl);
      await widget.player.play();
    }
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerScreen(track: _results[index], player: widget.player, onNext: widget.onNext, onPrev: widget.onPrev),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.maroon,
        title: TextField(
          controller: _controller,
          focusNode: _focus,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Search songs, artists... ',
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
          ),
          onChanged: _onChanged,
          onSubmitted: _search,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear, color: Colors.white),
            onPressed: () {
              _controller.clear();
              _onChanged('');
            },
          )
        ],
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, index) {
                final t = _results[index];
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
                    onPressed: () => _playAndOpen(index),
                  ),
                  onTap: () => _playAndOpen(index),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
