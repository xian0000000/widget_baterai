import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'firebase_web_options.dart';

/// Linux desktop has no native Firebase plugin at all, so auth goes through
/// the plain Identity Toolkit REST API there instead of the firebase_auth SDK.
bool get _useRestFallback => !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

/// ID token from the REST sign-in, used by [message_repo] to authorize writes
/// when running on the REST fallback path.
String? currentIdToken;

Future<void> signIn(String email, String password) async {
  if (_useRestFallback) {
    await _restSignIn(email, password);
    return;
  }
  await FirebaseAuth.instance.signInWithEmailAndPassword(
    email: email,
    password: password,
  );
}

Future<void> signOut() async {
  if (_useRestFallback) {
    currentIdToken = null;
    return;
  }
  await FirebaseAuth.instance.signOut();
}

Future<void> _restSignIn(String email, String password) async {
  final uri = Uri.parse(
    'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword'
    '?key=${webFirebaseOptions.apiKey}',
  );
  final response = await http.post(
    uri,
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'email': email,
      'password': password,
      'returnSecureToken': true,
    }),
  );
  if (response.statusCode != 200) {
    throw Exception('Login gagal: email atau password salah.');
  }
  final data = jsonDecode(response.body) as Map<String, dynamic>;
  currentIdToken = data['idToken'] as String?;
}
