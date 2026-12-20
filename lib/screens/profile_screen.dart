import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import 'premium_sheet.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _duitNow;

  @override
  void initState() {
    super.initState();
    final p = AppScope.read(context).profile;
    _name = TextEditingController(text: p.name);
    _phone = TextEditingController(text: p.phone);
    _duitNow = TextEditingController(text: p.duitNowId);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _duitNow.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter your name.')));
      return;
    }
    AppScope.read(context).updateProfile(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      duitNowId: _duitNow.text.trim(),
    );
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved')));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final taps = state.premiumTaps.values.fold(0, (a, b) => a + b);
    final reservations = state.premiumReservations.values.fold(0, (a, b) => a + b);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Your name')),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone number'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _duitNow,
            decoration: const InputDecoration(
              labelText: 'Your DuitNow ID',
              helperText: 'Friends see this on the pay screen when they owe you.',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Save')),
          const SizedBox(height: 28),
          Card(
            color: const Color(0xFFFFF8DF),
            child: ListTile(
              leading: const Icon(Icons.workspace_premium_rounded, color: Color(0xFF8C6D00)),
              title: const Text('See Premium plans', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Receipt scanning, recurring bills, reports, House plan'),
              onTap: () => showPremiumSheet(context, feature: 'Premium'),
            ),
          ),
          const SizedBox(height: 28),
          const Text('Pilot stats (for the team)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 4),
          const Text(
            'Fake-door test: how often premium features were tapped on this phone before they exist.',
            style: TextStyle(color: KK.soft, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$taps premium taps · $reservations reservations',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  if (state.premiumTaps.isEmpty) const Text('No taps yet.', style: TextStyle(color: KK.soft)),
                  for (final e in state.premiumTaps.entries) Text('${e.key}: ${e.value} taps'),
                  for (final e in state.premiumReservations.entries) Text('Reserved ${e.key}: ${e.value}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Reset demo data'),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Reset demo data?'),
                  content: const Text('This replaces all groups on this phone with the three demo groups.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
                  ],
                ),
              );
              if (ok == true && context.mounted) {
                await AppScope.read(context).resetDemoData();
                final p = state.profile;
                _name.text = p.name;
                _phone.text = p.phone;
                _duitNow.text = p.duitNowId;
              }
            },
          ),
          const SizedBox(height: 24),
          const Text(
            'KongsiKita prototype · Group 10, INFO 4303 Technopreneurship, IIUM',
            textAlign: TextAlign.center,
            style: TextStyle(color: KK.soft, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
