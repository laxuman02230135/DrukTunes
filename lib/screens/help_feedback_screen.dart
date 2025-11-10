import 'package:flutter/material.dart';
import '../constants/colors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HelpFeedbackScreen extends StatefulWidget {
  const HelpFeedbackScreen({super.key});

  @override
  State<HelpFeedbackScreen> createState() => _HelpFeedbackScreenState();
}

class _HelpFeedbackScreenState extends State<HelpFeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();

  final _faqs = const [
    {
      'q': "Why can’t I play a song?",
      'a': 'Check your internet connection and try again. If it persists, the audio URL may be unavailable.'
    },
    {
      'q': 'How do I upload my own music?',
      'a': 'Go to Upload tab, select a cover and audio file, then tap Upload. Ensure you are signed in.'
    },
    {
      'q': 'I forgot my password — how can I reset it?',
      'a': 'From Login, use the Forgot Password flow to receive a reset link in your email.'
    },
    {
      'q': 'Why can’t I like or save songs?',
      'a': 'You need to be signed in. If signed in, make sure database permissions allow likes for your account.'
    },
    {
      'q': 'My app crashes or doesn’t load properly.',
      'a': 'Try restarting the app, clearing cache, or reinstalling. Check network stability as well.'
    },
  ];

  @override
  void initState() {
    super.initState();
    final user = Supabase.instance.client.auth.currentUser;
    _emailCtrl.text = user?.email ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('Help & Feedback'),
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
                  Text('Help & Feedback', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  SizedBox(height: 8),
                  Text(
                    'Welcome to MusicPlatform Support! Here you can find quick answers and reach out to our support team for assistance.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Common Issues', style: TextStyle(color: AppColors.maroon, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ..._faqs.map((e) => _buildFaqCard(e['q']!, e['a']!)).toList(),
          const SizedBox(height: 16),
          Card(
            elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Need more help?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text(
                    "Didn’t find what you’re looking for? We’re here to help. Send us a message and our support team will get back to you soon.",
                  ),
                  const SizedBox(height: 16),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: InputDecoration(
                            labelText: 'Name',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailCtrl,
                          decoration: InputDecoration(
                            labelText: 'Email',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _msgCtrl,
                          decoration: InputDecoration(
                            labelText: 'Message',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          minLines: 4,
                          maxLines: 6,
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your message' : null,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.gold,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () {
                              if (!_formKey.currentState!.validate()) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('✅ Thank you for your feedback! We’ll get back to you via email shortly.')),
                              );
                              _msgCtrl.clear();
                            },
                            child: const Text('Send Feedback', style: TextStyle(color: AppColors.maroon, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Or email us at support@musicplatform.app'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqCard(String q, String a) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(q, style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.keyboard_arrow_down_rounded),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Align(alignment: Alignment.centerLeft, child: Text(a, style: const TextStyle(color: Colors.black87))),
          ],
        ),
      ),
    );
  }
}
