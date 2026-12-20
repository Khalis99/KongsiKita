import 'package:flutter/material.dart';

import '../logic/money.dart';
import '../logic/reminder.dart';
import '../logic/split.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import 'add_expense_screen.dart';
import 'member_dialog.dart';
import 'pay_screen.dart';
import 'premium_sheet.dart';
import 'profile_screen.dart';
import 'reminder_sheet.dart';

class GroupScreen extends StatelessWidget {
  const GroupScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final group = state.group(groupId);
    if (group == null) return const Scaffold(body: Center(child: Text('This group was deleted.')));

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(group.name),
          actions: [
            IconButton(
              tooltip: 'Add person',
              icon: const Icon(Icons.person_add_alt_1_rounded),
              onPressed: () async {
                final m = await showMemberDialog(context, newId: state.newId());
                if (m != null) state.addMember(group, m);
              },
            ),
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'delete') {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text('Delete "${group.name}"?'),
                      content: const Text('All its expenses and payments will be removed from this phone.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    Navigator.pop(context);
                    state.deleteGroup(group);
                  }
                }
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete group'))],
            ),
          ],
          bottom: const TabBar(
            labelStyle: TextStyle(fontWeight: FontWeight.w700),
            tabs: [Tab(text: 'Expenses'), Tab(text: 'Balances'), Tab(text: 'Settle up')],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddExpenseScreen(groupId: group.id)),
          ),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add expense', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        body: TabBarView(
          children: [
            _ExpensesTab(group: group),
            _BalancesTab(group: group),
            _SettleTab(group: group),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Expenses
// ---------------------------------------------------------------------------

class _ExpensesTab extends StatelessWidget {
  const _ExpensesTab({required this.group});
  final Group group;

  @override
  Widget build(BuildContext context) {
    final total = group.expenses.fold(0, (a, e) => a + e.amountSen);
    final (feature, blurb) = switch (group.kind) {
      GroupKind.house => ('Recurring bills', 'Split rent, TNB and Wi-Fi automatically every month'),
      GroupKind.trip => ('Trip report', 'Share an end-of-trip summary in the group chat'),
      GroupKind.club => ('Report export', 'Export a PDF or Excel report for your advisor'),
    };

    // Expenses and payments, newest first.
    final items = <(DateTime, Object)>[
      for (final e in group.expenses) (e.date, e),
      for (final s in group.settlements) (s.date, s),
    ]..sort((a, b) => b.$1.compareTo(a.$1));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Total spent ${formatRM(total)}',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: KK.soft)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          color: const Color(0xFFFFF8DF),
          child: ListTile(
            leading: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF8C6D00)),
            title: Row(children: [
              Flexible(child: Text(feature, style: const TextStyle(fontWeight: FontWeight.w700))),
              const SizedBox(width: 8),
              const PremiumBadge(),
            ]),
            subtitle: Text(blurb),
            onTap: () => showPremiumSheet(context, feature: feature),
          ),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Text('No expenses yet. Tap "Add expense" to log the first one.', textAlign: TextAlign.center),
          ),
        for (final (_, item) in items)
          if (item is Expense) _ExpenseTile(group: group, expense: item) else _SettlementTile(group: group, s: item as Settlement),
        if (items.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Tap an expense to see who paid and how it was split.',
            textAlign: TextAlign.center,
            style: TextStyle(color: KK.soft.withValues(alpha: .8), fontSize: 12),
          ),
        ],
      ],
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.group, required this.expense});
  final Group group;
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final e = expense;
    final myShare = e.owedSen[meId] ?? 0;
    final iPaid = e.payerId == meId;
    final (line, color) = iPaid
        ? (e.amountSen - myShare > 0 ? ('you lent ${formatRM(e.amountSen - myShare)}', KK.owed) : ('just you', KK.soft))
        : myShare > 0
            ? ('you owe ${formatRM(myShare)}', KK.owe)
            : ('not involved', KK.soft);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: KK.mint, borderRadius: BorderRadius.circular(12)),
        child: Icon(categoryIcon(e.category), color: KK.deep),
      ),
      title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('${state.displayName(group, e.payerId)} paid · ${_date(e.date)}'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(formatRM(e.amountSen), style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(line, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
      onTap: () => _showExpenseDetail(context, group, e),
    );
  }
}

class _SettlementTile extends StatelessWidget {
  const _SettlementTile({required this.group, required this.s});
  final Group group;
  final Settlement s;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: const Color(0xFFE7F8E5), borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.check_circle_rounded, color: Color(0xFF1FA855)),
      ),
      title: Text('${state.displayName(group, s.fromId)} paid ${state.displayName(group, s.toId)}'),
      subtitle: Text('Payment · ${_date(s.date)}'),
      trailing: Text(formatRM(s.amountSen), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1FA855))),
    );
  }
}

void _showExpenseDetail(BuildContext context, Group group, Expense e) {
  final state = AppScope.read(context);
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(e.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('${e.category} · ${_date(e.date)} · split ${e.mode.label.toLowerCase()}',
                style: const TextStyle(color: KK.soft)),
            const SizedBox(height: 16),
            Row(children: [
              Avatar(name: group.member(e.payerId)?.name ?? '?', isMe: e.payerId == meId),
              const SizedBox(width: 12),
              Expanded(
                child: Text('${state.displayName(group, e.payerId)} paid ${formatRM(e.amountSen)}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ]),
            const Divider(height: 28),
            for (final entry in e.owedSen.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  const SizedBox(width: 8),
                  Expanded(child: Text(state.displayName(group, entry.key))),
                  Text(formatRM(entry.value), style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: KK.owe),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Delete expense'),
              onPressed: () {
                state.deleteExpense(group, e);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Balances
// ---------------------------------------------------------------------------

class _BalancesTab extends StatelessWidget {
  const _BalancesTab({required this.group});
  final Group group;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final balances = netBalances(group);
    final transfers = simplifyDebts(balances);
    final unpaid = group.members.where((m) => (balances[m.id] ?? 0) < 0).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        const Text('Everyone’s live balance. Tap a person to add their phone or DuitNow ID.',
            style: TextStyle(color: KK.soft)),
        const SizedBox(height: 8),
        for (final m in group.members)
          _balanceRow(context, state, m, balances[m.id] ?? 0),
        const SizedBox(height: 16),
        if (unpaid.isNotEmpty)
          OutlinedButton.icon(
            icon: const Icon(Icons.campaign_rounded),
            label: Text('Remind all ${unpaid.length} who still owe'),
            onPressed: () {
              final lines = transfers.map((t) =>
                  '• ${group.member(t.fromId)?.name ?? '?'} → ${group.member(t.toId)?.name ?? '?'}: ${formatRM(t.amountSen)}');
              final msg = 'Assalamualaikum all! Friendly reminder from KongsiKita for "${group.name}". '
                  'Still to settle:\n${lines.join('\n')}\nThank you! 🙏';
              showReminderSheet(context, title: 'Remind the group', message: msg);
            },
          ),
      ],
    );
  }

  Widget _balanceRow(BuildContext context, AppState state, Member m, int b) {
    final (label, color) = b > 0
        ? ('gets back ${formatRM(b)}', KK.owed)
        : b < 0
            ? ('owes ${formatRM(-b)}', KK.owe)
            : ('settled up', KK.soft);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Avatar(name: m.name, isMe: m.isMe),
      title: Text(m.isMe ? 'You' : m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        m.duitNowId.isEmpty ? 'No DuitNow ID yet' : 'DuitNow ${m.duitNowId}',
        style: const TextStyle(fontSize: 12),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(999)),
        child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
      ),
      onTap: () async {
        if (m.isMe) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
          return;
        }
        final edited = await showMemberDialog(context, newId: m.id, existing: m);
        if (edited != null) {
          state.updateMember(group, m, name: edited.name, phone: edited.phone, duitNowId: edited.duitNowId);
        }
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Settle up
// ---------------------------------------------------------------------------

class _SettleTab extends StatelessWidget {
  const _SettleTab({required this.group});
  final Group group;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final transfers = simplifyDebts(netBalances(group));
    final naive = unsimplifiedDebtCount(group);

    if (transfers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.celebration_rounded, size: 56, color: KK.teal),
            SizedBox(height: 12),
            Text('Everyone is settled up!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            SizedBox(height: 4),
            Text('Keep the friendship, not the debt.', style: TextStyle(color: KK.soft)),
          ]),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: KK.mint, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            const Icon(Icons.auto_fix_high_rounded, color: KK.deep),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                naive > transfers.length
                    ? 'Debt simplifier: $naive separate debts become ${transfers.length} transfers.'
                    : '${transfers.length} transfer${transfers.length == 1 ? '' : 's'} settle the whole group.',
                style: const TextStyle(color: KK.deep, fontWeight: FontWeight.w700),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        for (final t in transfers) _TransferCard(group: group, t: t, state: state),
      ],
    );
  }
}

class _TransferCard extends StatelessWidget {
  const _TransferCard({required this.group, required this.t, required this.state});
  final Group group;
  final Transfer t;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final from = group.member(t.fromId)!;
    final to = group.member(t.toId)!;
    final iPay = from.isMe;
    final iReceive = to.isMe;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Avatar(name: from.name, isMe: from.isMe),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward_rounded, color: KK.soft, size: 20),
                ),
                Avatar(name: to.name, isMe: to.isMe),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${state.displayName(group, from.id)} ${iPay ? 'pay' : 'pays'} ${state.displayName(group, to.id)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(formatRM(t.amountSen),
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: iPay ? KK.owe : (iReceive ? KK.owed : KK.ink))),
              ]),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  if (iPay)
                    FilledButton.icon(
                      icon: const Icon(Icons.qr_code_2_rounded),
                      label: Text('Pay ${formatRM(t.amountSen)}'),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => PayScreen(groupId: group.id, toId: to.id, amountSen: t.amountSen)),
                      ),
                    )
                  else ...[
                    OutlinedButton.icon(
                      icon: const Icon(Icons.notifications_active_rounded),
                      label: const Text('Remind'),
                      onPressed: () => showReminderSheet(
                        context,
                        title: 'Remind ${from.name}',
                        phone: from.phone,
                        message: reminderMessage(
                          debtorName: from.name,
                          creditorName: iReceive ? state.profile.name : to.name,
                          amountSen: t.amountSen,
                          groupName: group.name,
                          duitNowId: to.duitNowId,
                        ),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.check_rounded),
                      label: Text(iReceive ? 'Mark received' : 'Record payment'),
                      onPressed: () => _recordPayment(context, from, to),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _recordPayment(BuildContext context, Member from, Member to) async {
    final ctrl = TextEditingController(text: (t.amountSen / 100).toStringAsFixed(2));
    final sen = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${from.isMe ? 'You' : from.name} paid ${to.isMe ? 'you' : to.name}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: 'RM ', labelText: 'Amount received'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final v = parseRM(ctrl.text);
              if (v == null || v == 0) return;
              Navigator.pop(ctx, v);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (sen != null) {
      state.recordSettlement(group, from.id, to.id, sen);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Recorded ${formatRM(sen)} payment')));
      }
    }
  }
}

String _date(DateTime d) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${months[d.month - 1]}';
}
