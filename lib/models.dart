// Data models. All money is stored as integer sen (RM1.00 = 100) to avoid
// floating-point rounding errors.

const String meId = 'me';

enum GroupKind { house, trip, club }

extension GroupKindInfo on GroupKind {
  String get label => switch (this) {
        GroupKind.house => 'House',
        GroupKind.trip => 'Trip',
        GroupKind.club => 'Club',
      };
}

enum SplitMode { equal, exact, shares }

extension SplitModeInfo on SplitMode {
  String get label => switch (this) {
        SplitMode.equal => 'Equally',
        SplitMode.exact => 'By amount',
        SplitMode.shares => 'By shares',
      };
}

const List<String> expenseCategories = [
  'Rent',
  'Utilities',
  'Wi-Fi',
  'Groceries',
  'Food',
  'Transport',
  'Accommodation',
  'Activities',
  'Event',
  'Other',
];

class Member {
  Member({
    required this.id,
    required this.name,
    this.phone = '',
    this.duitNowId = '',
  });

  final String id;
  String name;
  String phone;
  String duitNowId;

  bool get isMe => id == meId;

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'phone': phone, 'duitNowId': duitNowId};

  factory Member.fromJson(Map<String, dynamic> j) => Member(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: (j['phone'] ?? '') as String,
        duitNowId: (j['duitNowId'] ?? '') as String,
      );
}

class Expense {
  Expense({
    required this.id,
    required this.title,
    required this.amountSen,
    required this.payerId,
    required this.owedSen,
    required this.mode,
    required this.category,
    required this.date,
  });

  final String id;
  final String title;
  final int amountSen;
  final String payerId;

  /// How much each participant owes for this expense, in sen.
  /// The values always add up to [amountSen].
  final Map<String, int> owedSen;
  final SplitMode mode;
  final String category;
  final DateTime date;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amountSen': amountSen,
        'payerId': payerId,
        'owedSen': owedSen,
        'mode': mode.name,
        'category': category,
        'date': date.toIso8601String(),
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: j['id'] as String,
        title: j['title'] as String,
        amountSen: j['amountSen'] as int,
        payerId: j['payerId'] as String,
        owedSen: (j['owedSen'] as Map).map((k, v) => MapEntry(k as String, v as int)),
        mode: SplitMode.values.byName(j['mode'] as String),
        category: j['category'] as String,
        date: DateTime.parse(j['date'] as String),
      );
}

/// A repayment recorded between two members (money moved outside the app).
class Settlement {
  Settlement({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.amountSen,
    required this.date,
  });

  final String id;
  final String fromId;
  final String toId;
  final int amountSen;
  final DateTime date;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fromId': fromId,
        'toId': toId,
        'amountSen': amountSen,
        'date': date.toIso8601String(),
      };

  factory Settlement.fromJson(Map<String, dynamic> j) => Settlement(
        id: j['id'] as String,
        fromId: j['fromId'] as String,
        toId: j['toId'] as String,
        amountSen: j['amountSen'] as int,
        date: DateTime.parse(j['date'] as String),
      );
}

class Group {
  Group({
    required this.id,
    required this.name,
    required this.kind,
    required this.members,
    List<Expense>? expenses,
    List<Settlement>? settlements,
  })  : expenses = expenses ?? [],
        settlements = settlements ?? [];

  final String id;
  String name;
  GroupKind kind;
  final List<Member> members;
  final List<Expense> expenses;
  final List<Settlement> settlements;

  Member? member(String id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind.name,
        'members': members.map((m) => m.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'settlements': settlements.map((s) => s.toJson()).toList(),
      };

  factory Group.fromJson(Map<String, dynamic> j) => Group(
        id: j['id'] as String,
        name: j['name'] as String,
        kind: GroupKind.values.byName(j['kind'] as String),
        members: (j['members'] as List)
            .map((m) => Member.fromJson(m as Map<String, dynamic>))
            .toList(),
        expenses: (j['expenses'] as List)
            .map((e) => Expense.fromJson(e as Map<String, dynamic>))
            .toList(),
        settlements: (j['settlements'] as List)
            .map((s) => Settlement.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}
