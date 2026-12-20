import 'package:flutter/material.dart';

import '../logic/money.dart';
import '../logic/split.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import 'group_screen.dart';
import 'new_group_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final (owedToMe, iOwe) = state.myTotals();

    return Scaffold(
      appBar: AppBar(
        title: const Text('KongsiKita', style: TextStyle(color: KK.teal, fontWeight: FontWeight.w800, fontSize: 22)),
        actions: [
          IconButton(
            tooltip: 'Profile and DuitNow ID',
            icon: Avatar(name: state.profile.name, isMe: true, radius: 16),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final g = await Navigator.push<Group>(context, MaterialPageRoute(builder: (_) => const NewGroupScreen()));
          if (g != null && context.mounted) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => GroupScreen(groupId: g.id)));
          }
        },
        icon: const Icon(Icons.group_add_rounded),
        label: const Text('New group', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          _SummaryCard(owedToMe: owedToMe, iOwe: iOwe, name: state.profile.name),
          const SizedBox(height: 24),
          Text('Your groups', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (state.groups.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Text('No groups yet. Tap "New group" to start splitting.', textAlign: TextAlign.center),
            ),
          for (final g in state.groups) ...[
            _GroupTile(group: g),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.owedToMe, required this.iOwe, required this.name});
  final int owedToMe;
  final int iOwe;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: KK.teal, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hi $name 👋', style: const TextStyle(color: Color(0xFFE3F2EF), fontSize: 15)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _figure('Owed to you', owedToMe, KK.gold)),
              Container(width: 1, height: 44, color: Colors.white24),
              const SizedBox(width: 16),
              Expanded(child: _figure('You owe', iOwe, Colors.white)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _figure(String label, int sen, Color color) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFFBFE0DA), fontSize: 13)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(formatRM(sen), style: TextStyle(color: color, fontSize: 26, fontWeight: FontWeight.w800)),
          ),
        ],
      );
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group});
  final Group group;

  @override
  Widget build(BuildContext context) {
    final balance = netBalances(group)[meId] ?? 0;
    final (text, color) = balance > 0
        ? ('you are owed ${formatRM(balance)}', KK.owed)
        : balance < 0
            ? ('you owe ${formatRM(-balance)}', KK.owe)
            : ('settled up', KK.soft);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GroupScreen(groupId: group.id))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: KK.mint, borderRadius: BorderRadius.circular(14)),
                child: Icon(groupIcon(group.kind), color: KK.deep),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(group.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(
                      '${group.kind.label} · ${group.members.length} people · ${group.expenses.length} expenses',
                      style: const TextStyle(color: KK.soft, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: KK.soft),
            ],
          ),
        ),
      ),
    );
  }
}
