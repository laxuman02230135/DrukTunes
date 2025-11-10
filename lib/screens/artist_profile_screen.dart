import 'package:flutter/material.dart';
import '../constants/colors.dart';

class ArtistProfileScreen extends StatelessWidget {
  final String artistName;
  final String bannerImagePath;
  final String artistImagePath;
  final bool isVerified;

  final List<String> songs = [
    'Druk Melody',
    'Monastery Bells',
    'Mountain Echoes',
    'Prayer Chant',
  ]; // Dummy song list

  ArtistProfileScreen({
    required this.artistName,
    required this.bannerImagePath,
    required this.artistImagePath,
    this.isVerified = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.maroon,
            flexibleSpace: FlexibleSpaceBar(
              title: Row(
                children: [
                  Text(artistName, style: TextStyle(fontWeight: FontWeight.bold)),
                  if (isVerified)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(Icons.verified, color: AppColors.gold, size: 18),
                    ),
                ],
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(bannerImagePath, fit: BoxFit.cover),
                  Container(
                    color: Colors.black45,
                  ),
                  // Bhutanese pattern overlay (optional)
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundImage: AssetImage(artistImagePath),
                  ),
                  SizedBox(width: 20),
                  ElevatedButton(
                    onPressed: () {
                      // TODO: Follow artist action
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.deepOrange,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    ),
                    child: Text('Follow', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final song = songs[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.shade300,
                          blurRadius: 8,
                          offset: Offset(0, 6),
                        )
                      ],
                    ),
                    child: InkWell(
                      onTap: () {
                        // TODO: Play song action
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Text(
                            song,
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  );
                },
                childCount: songs.length,
              ),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
      ),
    );
  }
}
