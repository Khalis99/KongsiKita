import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../logic/money.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';

/// The version 1 "pay link": shows the amount and the payee's DuitNow ID so
/// the payer can transfer from their own banking app. KongsiKita never
/// touches the money.
class PayScreen extends StatelessWidget {
  const PayScreen({super.key, required this.groupId, required this.toId, required this.amountSen});
  final String groupId;
  final String toId;
  final int amountSen;

  Future<void> _copy(BuildContext context, String text, String what) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$what copied')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final group = state.group(groupId)!;
    final payee = group.member(toId)!;
    final amountText = (amountSen / 100).toStringAsFixed(2);
    final hasId = payee.duitNowId.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: Text('Pay ${payee.name}')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: KK.teal, borderRadius: BorderRadius.circular(22)),
            child: Column(children: [
              Avatar(name: payee.name, radius: 28),
              const SizedBox(height: 10),
              Text('You owe ${payee.name}', style: const TextStyle(color: Color(0xFFE3F2EF), fontSize: 15)),
              const SizedBox(height: 4),
              Text(formatRM(amountSen),
                  style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800)),
              Text('for ${group.name}', style: const TextStyle(color: Color(0xFFBFE0DA))),
            ]),
          ),
          const SizedBox(height: 20),
          if (hasId) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFDCE6E4), width: 2),
                ),
                child: Column(children: [
                  const Text('DuitNow', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFE6007E), fontSize: 18)),
                  const SizedBox(height: 8),
                  QrImageView(data: payee.duitNowId, size: 200, eyeStyle: const QrEyeStyle(color: KK.ink, eyeShape: QrEyeShape.square)),
                  const SizedBox(height: 4),
                  const Text('Prototype QR. Version 1 shows the payee’s own DuitNow QR.',
                      style: TextStyle(fontSize: 11, color: KK.soft)),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            _copyRow(context, 'DuitNow ID', payee.duitNowId, () => _copy(context, payee.duitNowId, 'DuitNow ID')),
            const SizedBox(height: 10),
            _copyRow(context, 'Amount', 'RM $amountText', () => _copy(context, amountText, 'Amount')),
            const SizedBox(height: 16),
            const Text(
              '1. Copy the DuitNow ID\n2. Open your banking app (MAE, CIMB Clicks, TNG eWallet…)\n'
              '3. Transfer the amount, then tap the button below',
              style: TextStyle(color: KK.soft, height: 1.5),
            ),
          ] else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${payee.name} hasn’t added a DuitNow ID yet. Pay them the usual way, '
                  'then mark it as paid. You can add their ID from the Balances tab.',
                ),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.check_circle_rounded),
            label: const Text('I’ve paid. Mark as settled'),
            onPressed: () {
              final messenger = ScaffoldMessenger.of(context);
              state.recordSettlement(group, meId, toId, amountSen);
              Navigator.pop(context);
              messenger.showSnackBar(
                SnackBar(content: Text('Payment of ${formatRM(amountSen)} to ${payee.name} recorded')),
              );
            },
          ),
          const SizedBox(height: 10),
          const Text(
            'Money goes straight from your bank to theirs. KongsiKita never holds your money.',
            textAlign: TextAlign.center,
            style: TextStyle(color: KK.soft, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _copyRow(BuildContext context, String label, String value, VoidCallback onCopy) => Card(
        child: ListTile(
          title: Text(label, style: const TextStyle(color: KK.soft, fontSize: 13)),
          subtitle: Text(value, style: const TextStyle(color: KK.ink, fontSize: 18, fontWeight: FontWeight.w800)),
          trailing: TextButton.icon(onPressed: onCopy, icon: const Icon(Icons.copy_rounded), label: const Text('Copy')),
        ),
      );
}
