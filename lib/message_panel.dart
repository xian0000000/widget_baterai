import 'package:flutter/material.dart';

import 'message_repo.dart' as message_repo;

class MessagePanel extends StatefulWidget {
  const MessagePanel({super.key});

  @override
  State<MessagePanel> createState() => _MessagePanelState();
}

class _MessagePanelState extends State<MessagePanel> {
  late final Stream<String> _messageStream = message_repo.messageStream();
  final _controller = TextEditingController();
  bool _sending = false;
  String? _error;

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await message_repo.writeMessage(text);
      _controller.clear();
    } catch (e) {
      setState(() => _error = 'Gagal mengirim: cek koneksi & Firebase Database Rules.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pesan di Widget Beranda', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            StreamBuilder<String>(
              stream: _messageStream,
              builder: (context, snapshot) {
                final value = snapshot.data;
                final text = (value == null || value.isEmpty) ? '(belum ada pesan)' : value;
                return Text(
                  'Pesan aktif: $text',
                  style: Theme.of(context).textTheme.bodyMedium,
                );
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                hintText: 'Tulis pesan untuk widget...',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _send(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: const Text('Kirim ke Widget'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
