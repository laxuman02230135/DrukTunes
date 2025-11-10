import 'package:flutter/material.dart';
import '../constants/colors.dart';
import 'login_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'help_feedback_screen.dart';
import 'about_app_screen.dart';

class ProfileScreen extends StatefulWidget {

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notifications = true;
  bool _dark = false;
  int _likes = 0;
  int _playlists = 0;
  int _recent = 0;
  bool _loadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      setState(() {
        _likes = 0;
        _playlists = 0;
        _recent = 0;
        _loadingStats = false;
      });
      return;
    }
    try {
      final sb = Supabase.instance.client;
      final likes = await sb.from('likes').select('id').eq('user_id', uid);
      final pls = await sb.from('playlists').select('id').eq('user_id', uid);
      final rec = await sb.from('history').select('id').eq('user_id', uid);
      setState(() {
        _likes = likes.length;
        _playlists = pls.length;
        _recent = rec.length;
        _loadingStats = false;
      });
    } catch (_) {
      setState(() {
        _likes = 0;
        _playlists = 0;
        _recent = 0;
        _loadingStats = false;
      });
    }
  }

  Future<void> _resetPassword(BuildContext context) async {
    final email = Supabase.instance.client.auth.currentUser?.email;
    if (email == null || email.isEmpty) return;
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(
        email,
        redirectTo: 'com.example.musicplatform://login-callback',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset email sent')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _showEditProfile(BuildContext context, String currentName) async {
    final c = TextEditingController(text: currentName);
    final user = Supabase.instance.client.auth.currentUser;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Edit Profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextField(
                  controller: c,
                  decoration: const InputDecoration(labelText: 'Display name'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () async {
                      final name = c.text.trim();
                      if (name.isEmpty || user == null) {
                        Navigator.pop(ctx);
                        return;
                      }
                      try {
                        await Supabase.instance.client.auth.updateUser(UserAttributes(data: {'username': name}));
                        await Supabase.instance.client.from('users').upsert({'id': user.id, 'email': user.email, 'username': name});
                        if (!mounted) return;
                        setState(() {});
                        Navigator.pop(ctx);
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                      }
                    },
                    child: const Text('Save', style: TextStyle(color: AppColors.maroon, fontWeight: FontWeight.w700)),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final username = user?.userMetadata?['username'] as String?;
    final displayName = (username != null && username.isNotEmpty) ? username : (user?.email != null ? user!.email!.split('@').first : 'Guest');
    final email = user?.email ?? '';
    final String? photoUrl = null;
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';

    final background = _dark ? AppColors.backgroundDark : AppColors.cream;
    final cardBg = _dark ? const Color(0xFF1E1E1E) : Colors.white;
    final textPrimary = _dark ? Colors.white : AppColors.textPrimary;
    final textSecondary = _dark ? Colors.white70 : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: Text('Profile', style: TextStyle(color: Colors.white)),
        backgroundColor: AppColors.maroon,
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: Colors.white),
            onPressed: () {
              // TODO: Open settings
            },
          )
        ],
      ),
      body: Stack(
        children: [
          Container(
            height: 200,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: AppColors.primaryGradient,
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    color: cardBg,
                    elevation: 8,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 36,
                            backgroundColor: AppColors.maroon,
                            backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                            child: photoUrl == null
                                ? Text(
                                    initial,
                                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(displayName, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: textPrimary)),
                                const SizedBox(height: 4),
                                Text(email, style: TextStyle(color: textSecondary)),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        // TODO: Edit profile action
                                        _showEditProfile(context, displayName);
                                      },
                                      icon: const Icon(Icons.edit_outlined, size: 18),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.maroon,
                                        side: const BorderSide(color: AppColors.gold),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      ),
                                      label: const Text('Edit Profile'),
                                    ),
                                  ],
                                )
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(child: _buildStatCard('Liked', _likes, Icons.favorite, Colors.redAccent, cardBg, textPrimary, textSecondary)),
                      const SizedBox(width: 12),
                      Expanded(child: _buildStatCard('Playlists', _playlists, Icons.queue_music, AppColors.deepOrange, cardBg, textPrimary, textSecondary)),
                      const SizedBox(width: 12),
                      Expanded(child: _buildStatCard('Recent', _recent, Icons.history, AppColors.accentBlue, cardBg, textPrimary, textSecondary)),
                    ],
                  ),
                  if (_loadingStats) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
                  const SizedBox(height: 16),

                  Card(
                    color: cardBg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: Column(
                      children: [
                        SwitchListTile.adaptive(
                          secondary: Icon(Icons.notifications_outlined, color: AppColors.accentGreen),
                          title: const Text('Notifications'),
                          value: _notifications,
                          onChanged: (v) => setState(() => _notifications = v),
                        ),
                        const Divider(height: 1),
                        SwitchListTile.adaptive(
                          secondary: Icon(Icons.dark_mode_outlined, color: AppColors.deepOrange),
                          title: const Text('Dark Theme'),
                          value: _dark,
                          onChanged: (v) => setState(() => _dark = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Card(
                    color: cardBg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(Icons.help_outline, color: AppColors.accentBlue),
                          title: const Text('Help & Feedback'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const HelpFeedbackScreen()),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(Icons.info_outline, color: AppColors.gold),
                          title: const Text('About App'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AboutAppScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        await Supabase.instance.client.auth.signOut();
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => LoginScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text('Version 1.0.0', style: TextStyle(color: textSecondary)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, int count, IconData icon, Color iconColor, Color cardBg, Color textPrimary, Color textSecondary) {
    return Card(
      color: cardBg,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(color: iconColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.all(8),
                  child: Icon(icon, color: iconColor),
                ),
                const Spacer(),
                Text('$count', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: textPrimary)),
              ],
            ),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(color: textSecondary)),
          ],
        ),
      ),
    );
  }
}
