import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<AuthResponse> signInWithEmail(String email, String password) async {
    return await _supabase.auth
        .signInWithPassword(email: email, password: password)
        .timeout(const Duration(seconds: 30));
  }

  Future<AuthResponse> signUpWithEmail({required String email, required String password, required String username}) async {
    final res = await _supabase.auth
        .signUp(email: email, password: password, data: {'username': username})
        .timeout(const Duration(seconds: 30));

    final user = res.user;
    if (user != null) {
      try {
        await _supabase.from('users').upsert({
          'id': user.id,
          'email': user.email,
          'username': username,
        });
      } catch (_) {}
    }
    return res;
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  User? get currentUser => _supabase.auth.currentUser;

  Future<void> signInWithGoogle() async {
    final redirect = 'com.example.musicplatform://login-callback';
    await _supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: redirect,
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  Stream<AuthState> onAuthStateChanged() => _supabase.auth.onAuthStateChange;
}
