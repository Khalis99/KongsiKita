import 'package:flutter/material.dart';

import '../logic/money.dart';
import '../logic/split.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import 'premium_sheet.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key, required this.groupId});
  final String groupId;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _title = TextEditingController();
  final _amount = TextEditingController();
  String _category = 'Food';
  String _payerId = meId;
  SplitMode _mode = SplitMode.equal;
  final Set<String> _included = {};
  final Map<String, TextEditingController> _exact = {};
  final Map<String, int> _shares = {};
  bool _initialised = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    final g = AppScope.read(context).group(widget.groupId)!;
    for (final m in g.members) {
      _included.add(m.id);
      _exact[m.id] = TextEditingController()..addListener(() => setState(() {}));
      _shares[m.id] = 1;
    }
    _category = switch (g.kind) {
      GroupKind.house => 'Groceries',
      GroupKind.trip => 'Food',
      GroupKind.club => 'Event',
    };
    _amount.addListener(() => setState(() {}));
    _initialised = true;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    for (final c in _exact.values) {
      c.dispose();
    }
    super.dispose();
  }

  int get _totalSen => parseRM(_amount.text) ?? 0;

  /// The split as it would be saved right now, or null if it is not valid yet.
  Map<String, int>? _computeSplit() {
    final total = _totalSen;
    if (total <= 0) return null;
    switch (_mode) {
      case SplitMode.equal:
        if (_included.isEmpty) return null;
        final g = AppScope.read(context).group(widget.groupId)!;
        // Keep member order so leftover sen go to the same people each time.
        return splitEqually(total, g.members.map((m) => m.id).where(_included.contains).toList());
      case SplitMode.exact:
        final parts = <String, int>{};
        for (final e in _exact.entries) {
          final v = parseRM(e.value.text) ?? 0;
          if (v > 0) parts[e.key] = v;
        }
        final sum = parts.values.fold(0, (a, b) => a + b);
        return (sum == total && parts.isNotEmpty) ? parts : null;
      case SplitMode.shares:
        final s = splitByShares(total, _shares);
        return s.isEmpty ? null : s;
    }
  }

  void _save() {
    final state = AppScope.read(context);
    final g = state.group(widget.groupId)!;
    final title = _title.text.trim();
    String? problem;
    if (title.isEmpty) {
      problem = 'Say what the expense was for.';
    } else if (_totalSen <= 0) {
      problem = 'Enter the amount paid.';
    } else if (_computeSplit() == null) {
      problem = _mode == SplitMode.exact
          ? 'The amounts must add up to ${formatRM(_totalSen)}.'
          : 'Choose at least one person to split with.';
    }
    if (problem != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
    state.addExpense(
      g,
      Expense(
        id: state.newId(),
        title: title,
        amountSen: _totalSen,
        payerId: _payerId,
        owedSen: _computeSplit()!,
        mode: _mode,
        category: _category,
        date: DateTime.now(),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final g = state.group(widget.groupId)!;
    final split = _computeSplit();
    final exactSum = _exact.values.fold(0, (a, c) => a + (parseRM(c.text) ?? 0));

    return Scaffold(
      appBar: AppBar(title: const Text('Add expense')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Receipt scanning: premium fake door.
          Card(
            color: const Color(0xFFFFF8DF),
            child: ListTile(
              leading: const Icon(Icons.document_scanner_rounded, color: Color(0xFF8C6D00)),
              title: const Row(children: [
                Flexible(child: Text('Scan a receipt', style: TextStyle(fontWeight: FontWeight.w700))),
                SizedBox(width: 8),
                PremiumBadge(),
              ]),
              subtitle: const Text('Take a photo and the amount fills in for you'),
              onTap: () => showPremiumSheet(context, feature: 'Receipt scanning'),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'What was it for?', hintText: 'e.g. Nasi kandar, TNB bill'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(labelText: 'Amount', prefixText: 'RM '),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final c in expenseCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(categoryIcon(c), size: 18),
                      label: Text(c),
                      selected: _category == c,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _payerId,
            decoration: const InputDecoration(labelText: 'Paid by'),
            items: [
              for (final m in g.members) DropdownMenuItem(value: m.id, child: Text(m.isMe ? 'You' : m.name)),
            ],
            onChanged: (v) => setState(() => _payerId = v ?? meId),
          ),
          const SizedBox(height: 20),
          const Text('Split', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          SegmentedButton<SplitMode>(
            showSelectedIcon: false,
            segments: [for (final m in SplitMode.values) ButtonSegment(value: m, label: Text(m.label))],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 6),
          Text(
            switch (_mode) {
              SplitMode.equal => 'Tick who joined. Only they share the cost.',
              SplitMode.exact => 'Type what each person had. Left to assign: ${formatRM(_totalSen - exactSum)}',
              SplitMode.shares => 'e.g. nights stayed: someone who stayed 2 nights pays less than someone who stayed 3.',
            },
            style: TextStyle(
              color: _mode == SplitMode.exact && _totalSen > 0 && exactSum != _totalSen ? KK.owe : KK.soft,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          for (final m in g.members) _memberRow(m, split),
          const SizedBox(height: 20),
          FilledButton(onPressed: _save, child: const Text('Save expense')),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _memberRow(Member m, Map<String, int>? split) {
    final name = m.isMe ? 'You' : m.name;
    final share = split?[m.id];
    final shareText = Text(
      share == null ? '' : formatRM(share),
      style: const TextStyle(fontWeight: FontWeight.w700, color: KK.deep),
    );

    switch (_mode) {
      case SplitMode.equal:
        return CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _included.contains(m.id),
          onChanged: (v) => setState(() => v == true ? _included.add(m.id) : _included.remove(m.id)),
          secondary: Avatar(name: m.name, isMe: m.isMe),
          title: Row(children: [Expanded(child: Text(name)), shareText]),
          controlAffinity: ListTileControlAffinity.trailing,
        );
      case SplitMode.exact:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Avatar(name: m.name, isMe: m.isMe),
            const SizedBox(width: 12),
            Expanded(child: Text(name)),
            SizedBox(
              width: 130,
              child: TextField(
                controller: _exact[m.id],
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.right,
                decoration: const InputDecoration(prefixText: 'RM ', isDense: true, hintText: '0.00'),
              ),
            ),
          ]),
        );
      case SplitMode.shares:
        final n = _shares[m.id] ?? 0;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Avatar(name: m.name, isMe: m.isMe),
            const SizedBox(width: 12),
            Expanded(child: Text(name)),
            shareText,
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'One share less',
              onPressed: n > 0 ? () => setState(() => _shares[m.id] = n - 1) : null,
              icon: const Icon(Icons.remove_circle_outline_rounded),
            ),
            SizedBox(width: 24, child: Text('$n', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
            IconButton(
              tooltip: 'One share more',
              onPressed: () => setState(() => _shares[m.id] = n + 1),
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
          ]),
        );
    }
  }
}
