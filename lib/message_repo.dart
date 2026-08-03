import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auth_repo.dart' as auth_repo;

const _databaseUrl = 'https://widget-hp-default-rtdb.asia-southeast1.firebasedatabase.app';

/// Linux desktop has no native firebase_database plugin, so it talks to the
/// Realtime Database's plain REST/SSE API instead of the native SDK.
bool get _useRestFallback => !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

DatabaseReference? _nativeRef;
DatabaseReference _nativeMessageRef() {
  return _nativeRef ??= FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: _databaseUrl,
  ).ref('message');
}

Stream<String> messageStream() {
  if (_useRestFallback) return _restMessageStream();
  return _nativeMessageRef().onValue.map((event) {
    return event.snapshot.value?.toString() ?? '';
  });
}

Future<void> writeMessage(String text) async {
  if (_useRestFallback) {
    await _restWriteMessage(text);
    return;
  }
  await _nativeMessageRef().set(text);
}

// --- REST/SSE fallback used on Linux desktop ---

Stream<String> _restMessageStream() {
  final controller = StreamController<String>();
  final client = http.Client();
  final uri = Uri.parse('$_databaseUrl/message.json');

  Future<void> connect() async {
    try {
      final request = http.Request('GET', uri);
      request.headers['Accept'] = 'text/event-stream';
      final response = await client.send(request);
      var buffer = '';
      await for (final chunk in response.stream.transform(utf8.decoder)) {
        buffer += chunk;
        while (buffer.contains('\n\n')) {
          final splitIndex = buffer.indexOf('\n\n');
          final rawEvent = buffer.substring(0, splitIndex);
          buffer = buffer.substring(splitIndex + 2);

          String? dataLine;
          for (final line in rawEvent.split('\n')) {
            if (line.startsWith('data:')) {
              dataLine = line.substring(5).trim();
            }
          }
          if (dataLine == null) continue;
          try {
            final decoded = jsonDecode(dataLine);
            if (decoded is Map && decoded.containsKey('data')) {
              controller.add(decoded['data']?.toString() ?? '');
            }
          } catch (_) {
            // Ignore keep-alive/malformed chunks.
          }
        }
      }
    } catch (e) {
      controller.addError(e);
    }
  }

  connect();
  controller.onCancel = client.close;
  return controller.stream;
}

Future<void> _restWriteMessage(String text) async {
  final token = auth_repo.currentIdToken;
  final uri = Uri.parse(
    '$_databaseUrl/message.json${token != null ? '?auth=$token' : ''}',
  );
  final response = await http.put(uri, body: jsonEncode(text));
  if (response.statusCode != 200) {
    throw Exception('Gagal menulis pesan (${response.statusCode}).');
  }
}
