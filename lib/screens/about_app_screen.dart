import 'package:flutter/material.dart';
import '../constants/colors.dart';

class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('About App'),
        backgroundColor: AppColors.maroon,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('🎵 MusicPlatform', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  SizedBox(height: 8),
                  Text('Version: v1.0.0'),
                  Text('Build Date: November 2025'),
                  SizedBox(height: 8),
                  Text('"Stream, Upload, and Vibe with your favorite music."', style: TextStyle(fontStyle: FontStyle.italic)),
                  SizedBox(height: 8),
                  Text('Developer: Developed by Laxu Man Ghalley'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'MusicPlatform was built for music lovers who want to explore, share, and enjoy music freely. Our mission is to make discovering songs and artists easier and more personal.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Features', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  SizedBox(height: 8),
                  _FeatureRow(icon: Icons.headphones, text: 'Stream songs instantly'),
                  _FeatureRow(icon: Icons.upload_rounded, text: 'Upload your own music'),
                  _FeatureRow(icon: Icons.favorite, text: 'Like and save your favorites'),
                  _FeatureRow(icon: Icons.queue_music, text: 'Create playlists that match your mood'),
                  _FeatureRow(icon: Icons.history, text: 'Track your history anytime'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Contact & Policies', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text('Email: support@musicplatform.app'),
                  const Text('Website: www.musicplatform.app'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Privacy Policy (coming soon)')));
                        },
                        child: const Text('Privacy Policy'),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Terms of Use (coming soon)')));
                        },
                        child: const Text('Terms of Use'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Center(child: Text('© 2025 MusicPlatform. All rights reserved.')),
          const SizedBox(height: 4),
          const Center(child: Text('Made with Flutter.')),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _FeatureRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, color: AppColors.deepOrange),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
