import '../models.dart';

/// Splits [totalSen] equally between [participantIds]. Leftover sen from
/// rounding go one each to the first participants, so the parts always add
/// up to the total exactly.
Map<String, int> splitEqually(int totalSen, List<String> participantIds) {
  if (participantIds.isEmpty) return {};
  final n = participantIds.length;
  final base = totalSen ~/ n;
  var remainder = totalSen - base * n;
  final result = <String, int>{};
  for (final id in participantIds) {
    result[id] = base + (remainder > 0 ? 1 : 0);
    if (remainder > 0) remainder--;
  }
  return result;
}

/// Splits [totalSen] in proportion to [shares] (e.g. 2 nights vs 3 nights),
/// using the largest-remainder method so the parts add up to the total.
Map<String, int> splitByShares(int totalSen, Map<String, int> shares) {
  final active = Map.fromEntries(shares.entries.where((e) => e.value > 0));
  final totalShares = active.values.fold(0, (a, b) => a + b);
  if (totalShares == 0) return {};
  final result = <String, int>{};
  final remainders = <String, int>{};
  var allocated = 0;
  for (final e in active.entries) {
    final exact = totalSen * e.value;
    result[e.key] = exact ~/ totalShares;
    remainders[e.key] = exact % totalShares;
    allocated += result[e.key]!;
  }
  var left = totalSen - allocated;
  final order = remainders.keys.toList()
    ..sort((a, b) => remainders[b]!.compareTo(remainders[a]!));
  for (final id in order) {
    if (left == 0) break;
    result[id] = result[id]! + 1;
    left--;
  }
  return result;
}

/// Net balance per member in sen. Positive means the group owes them money;
/// negative means they owe the group.
Map<String, int> netBalances(Group group) {
  final net = {for (final m in group.members) m.id: 0};
  for (final e in group.expenses) {
    net[e.payerId] = (net[e.payerId] ?? 0) + e.amountSen;
    e.owedSen.forEach((id, sen) => net[id] = (net[id] ?? 0) - sen);
  }
  for (final s in group.settlements) {
    net[s.fromId] = (net[s.fromId] ?? 0) + s.amountSen;
    net[s.toId] = (net[s.toId] ?? 0) - s.amountSen;
  }
  return net;
}

class Transfer {
  const Transfer(this.fromId, this.toId, this.amountSen);
  final String fromId;
  final String toId;
  final int amountSen;

  @override
  String toString() => 'Transfer($fromId -> $toId: $amountSen)';
}

/// Debt simplifier: matches the biggest debtor with the biggest creditor
/// repeatedly, so the group settles with at most (members − 1) transfers.
List<Transfer> simplifyDebts(Map<String, int> balances) {
  final creditors = <MapEntry<String, int>>[];
  final debtors = <MapEntry<String, int>>[];
  balances.forEach((id, sen) {
    if (sen > 0) creditors.add(MapEntry(id, sen));
    if (sen < 0) debtors.add(MapEntry(id, -sen));
  });

  final transfers = <Transfer>[];
  while (creditors.isNotEmpty && debtors.isNotEmpty) {
    creditors.sort((a, b) => b.value.compareTo(a.value));
    debtors.sort((a, b) => b.value.compareTo(a.value));
    final c = creditors.first;
    final d = debtors.first;
    final amount = c.value < d.value ? c.value : d.value;
    transfers.add(Transfer(d.key, c.key, amount));
    creditors[0] = MapEntry(c.key, c.value - amount);
    debtors[0] = MapEntry(d.key, d.value - amount);
    creditors.removeWhere((e) => e.value == 0);
    debtors.removeWhere((e) => e.value == 0);
  }
  return transfers;
}

/// How many separate debts there would be without simplifying: one for each
/// pair of people where money is still owed, based on who paid for whom.
int unsimplifiedDebtCount(Group group) {
  final pair = <String, int>{}; // key "a|b" with a < b: positive = b owes a
  void add(String creditor, String debtor, int sen) {
    if (creditor == debtor || sen == 0) return;
    final flip = creditor.compareTo(debtor) > 0;
    final key = flip ? '$debtor|$creditor' : '$creditor|$debtor';
    pair[key] = (pair[key] ?? 0) + (flip ? -sen : sen);
  }

  for (final e in group.expenses) {
    e.owedSen.forEach((id, sen) => add(e.payerId, id, sen));
  }
  for (final s in group.settlements) {
    add(s.fromId, s.toId, s.amountSen);
  }
  return pair.values.where((v) => v != 0).length;
}
