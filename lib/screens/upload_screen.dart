import 'dart:io';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_screen.dart';

class UploadScreen extends StatefulWidget {
  @override
  _UploadScreenState createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _genreCtrl = TextEditingController();
  XFile? _cover;
  PlatformFile? _audio;
  bool _uploading = false;
  double _progress = 0.0;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _genreCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 90);
    if (x != null) setState(() => _cover = x);
  }

  Future<void> _pickAudio() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['mp3', 'm4a', 'aac', 'wav', 'flac']);
    if (res != null && res.files.isNotEmpty) setState(() => _audio = res.files.first);
  }

  Future<void> _upload() async {
    if (!_formKey.currentState!.validate()) return;
    if (_cover == null || _audio == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select cover image and audio file')));
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please sign in to upload')));
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }
    setState(() { _uploading = true; _progress = 0.0; });
    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final sb = Supabase.instance.client;
      final storage = sb.storage.from('music');
      final coverPath = 'covers/${user.id}/$ts.jpg';
      await storage.upload(coverPath, File(_cover!.path), fileOptions: const FileOptions(contentType: 'image/jpeg'));
      setState(() { _progress = 0.4; });
      final coverUrl = storage.getPublicUrl(coverPath);

      final audioExt = _audio!.extension ?? 'mp3';
      final audioPath = _audio!.path!;
      final audioStoragePath = 'audio/${user.id}/$ts.$audioExt';
      await storage.upload(audioStoragePath, File(audioPath), fileOptions: FileOptions(contentType: 'audio/$audioExt'));
      setState(() { _progress = 1.0; });
      final audioUrl = storage.getPublicUrl(audioStoragePath);

      final songId = 'u_${user.id}_$ts';
      await sb.from('songs').insert({
        'id': songId,
        'title': _titleCtrl.text.trim(),
        'artist': '',
        'album': '',
        'cover_url': coverUrl,
        'audio_url': audioUrl,
        'uploaded_by': user.id,
      });

      if (!mounted) return;
      setState(() { _uploading = false; _progress = 0.0; _cover = null; _audio = null; _titleCtrl.clear(); _genreCtrl.clear(); });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Upload complete')));
    } catch (e) {
      if (!mounted) return;
      setState(() { _uploading = false; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('Upload Song'),
        backgroundColor: AppColors.maroon,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Song Title',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter song title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _genreCtrl,
                decoration: InputDecoration(
                  labelText: 'Genre',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter genre' : null,
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.image_outlined),
                      label: Text(_cover == null ? 'Choose Cover' : 'Change Cover'),
                      onPressed: _uploading ? null : _pickCover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (_cover != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(File(_cover!.path), width: 64, height: 64, fit: BoxFit.cover),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.audiotrack_outlined),
                      label: Text(_audio == null ? 'Choose Audio' : (_audio!.name.length > 18 ? _audio!.name.substring(0, 18) + '…' : _audio!.name)),
                      onPressed: _uploading ? null : _pickAudio,
                    ),
                  ),
                ],
              ),

              if (_uploading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(value: _progress == 0.0 ? null : _progress.clamp(0.0, 1.0)),
              ],

              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: _uploading ? null : _upload,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: const Text('Upload Song', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
