import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../logic/reminder.dart';
import '../theme.dart';

/// Shows a reminder message with "Send on WhatsApp" and "Copy" buttons.
Future<void> showReminderSheet(
  BuildContext context, {
  required String title,
  required String message,
  String phone = '',
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text(
              'KongsiKita writes the reminder so you don’t have to ask yourself.',
              style: TextStyle(color: KK.soft),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFFE7F8E5), borderRadius: BorderRadius.circular(14)),
              child: SelectableText(message, style: const TextStyle(fontSize: 15, height: 1.4)),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1FA855)),
              icon: const Icon(Icons.chat_rounded),
              label: Text(phone.isEmpty ? 'Send on WhatsApp' : 'Send on WhatsApp to $phone'),
              onPressed: () async {
                final ok = await launchUrl(whatsAppUri(phone, message), mode: LaunchMode.externalApplication);
                if (!ok && ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Could not open WhatsApp.')));
                }
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy message'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: message));
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reminder copied')));
                }
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Version 1 will also send scheduled push reminders automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(color: KK.soft, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
