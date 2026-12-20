import 'package:flutter_test/flutter_test.dart';
import 'package:kongsikita/logic/money.dart';
import 'package:kongsikita/logic/reminder.dart';
import 'package:kongsikita/logic/split.dart';
import 'package:kongsikita/models.dart';

int sum(Map<String, int> m) => m.values.fold(0, (a, b) => a + b);

Expense exp(String payer, int sen, Map<String, int> owed) => Expense(
      id: 'e$payer$sen',
      title: 't',
      amountSen: sen,
      payerId: payer,
      owedSen: owed,
      mode: SplitMode.equal,
      category: 'Food',
      date: DateTime(2026, 12, 1),
    );

Group groupOf(List<String> ids) => Group(
      id: 'g',
      name: 'G',
      kind: GroupKind.trip,
      members: [for (final id in ids) Member(id: id, name: id)],
    );

void main() {
  group('money', () {
    test('formats ringgit with thousands separators', () {
      expect(formatRM(0), 'RM0.00');
      expect(formatRM(5), 'RM0.05');
      expect(formatRM(160000), 'RM1,600.00');
      expect(formatRM(123456789), 'RM1,234,567.89');
      expect(formatRM(-18000), '−RM180.00');
    });

    test('parses user input into sen', () {
      expect(parseRM('12'), 1200);
      expect(parseRM('12.5'), 1250);
      expect(parseRM(' RM 1,200.05 '), 120005);
      expect(parseRM('0.99'), 99);
      expect(parseRM(''), isNull);
      expect(parseRM('abc'), isNull);
      expect(parseRM('1.234'), isNull);
      expect(parseRM('-5'), isNull);
    });
  });

  group('splitting', () {
    test('equal split hands out leftover sen and adds up exactly', () {
      final s = splitEqually(1000, ['a', 'b', 'c']);
      expect(s, {'a': 334, 'b': 333, 'c': 333});
      expect(sum(s), 1000);
    });

    test('shares split is proportional and adds up exactly', () {
      final s = splitByShares(60000, {'a': 3, 'b': 3, 'c': 3, 'd': 3, 'e': 2});
      expect(sum(s), 60000);
      expect(s['e']! < s['a']!, isTrue);
      final odd = splitByShares(100, {'a': 1, 'b': 1, 'c': 1});
      expect(sum(odd), 100);
    });

    test('zero shares are left out', () {
      expect(splitByShares(1000, {'a': 1, 'b': 0}), {'a': 1000});
      expect(splitByShares(1000, {'a': 0}), isEmpty);
    });
  });

  group('balances and debt simplifier', () {
    test('net balances add up to zero', () {
      final g = groupOf(['a', 'b', 'c']);
      g.expenses.add(exp('a', 9000, splitEqually(9000, ['a', 'b', 'c'])));
      g.expenses.add(exp('b', 3000, splitEqually(3000, ['a', 'b', 'c'])));
      final b = netBalances(g);
      expect(sum(b), 0);
      expect(b, {'a': 5000, 'b': -1000, 'c': -4000});
    });

    test('settlements reduce what is owed', () {
      final g = groupOf(['a', 'b']);
      g.expenses.add(exp('a', 2000, {'a': 1000, 'b': 1000}));
      g.settlements.add(Settlement(id: 's', fromId: 'b', toId: 'a', amountSen: 1000, date: DateTime(2026)));
      expect(netBalances(g), {'a': 0, 'b': 0});
      expect(simplifyDebts(netBalances(g)), isEmpty);
    });

    test('simplifier settles everyone in at most n-1 transfers', () {
      final balances = {'a': 5000, 'b': -1000, 'c': -4000, 'd': 2500, 'e': -2500};
      final t = simplifyDebts(balances);
      expect(t.length, lessThanOrEqualTo(4));
      final after = Map.of(balances);
      for (final x in t) {
        after[x.fromId] = after[x.fromId]! + x.amountSen;
        after[x.toId] = after[x.toId]! - x.amountSen;
      }
      expect(after.values.every((v) => v == 0), isTrue);
    });

    test('a chain of debts collapses into one transfer', () {
      // c owes b RM10, b owes a RM10 → c pays a directly.
      final g = groupOf(['a', 'b', 'c']);
      g.expenses.add(exp('a', 1000, {'b': 1000}));
      g.expenses.add(exp('b', 1000, {'c': 1000}));
      expect(unsimplifiedDebtCount(g), 2);
      final t = simplifyDebts(netBalances(g));
      expect(t.length, 1);
      expect((t.first.fromId, t.first.toId, t.first.amountSen), ('c', 'a', 1000));
    });
  });

  group('reminders', () {
    test('Malaysian numbers become wa.me format', () {
      expect(waPhone('012-345 6789'), '60123456789');
      expect(waPhone('+60123456789'), '60123456789');
      expect(waPhone(''), '');
    });

    test('message names the amount and DuitNow ID', () {
      final m = reminderMessage(
          debtorName: 'Danial', creditorName: 'Aiman', amountSen: 18000, groupName: 'Langkawi trip', duitNowId: '0111');
      expect(m, contains('RM180.00'));
      expect(m, contains('0111'));
      expect(m, contains('Langkawi trip'));
    });
  });
}
