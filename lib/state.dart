import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'logic/split.dart';
import 'models.dart';

/// Holds everything the app shows and saves it on the device.
///
/// The prototype keeps data locally (shared_preferences). In version 1 this
/// class is the seam where Firebase Auth + Firestore would plug in.
class AppState extends ChangeNotifier {
  static const _storageKey = 'kongsikita_state_v1';

  Member profile = Member(id: meId, name: 'Khalis');
  final List<Group> groups = [];

  /// Fake-door counters: how many times each premium feature was tapped,
  /// and how many times someone pressed "Reserve Premium".
  final Map<String, int> premiumTaps = {};
  final Map<String, int> premiumReservations = {};

  SharedPreferences? _prefs;
  final _rng = Random();

  String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rng.nextInt(1 << 20).toRadixString(36)}';

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_storageKey);
    if (raw == null) {
      _seedDemoData();
      await _save();
    } else {
      try {
        _fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (e) {
        debugPrint('Could not read saved data, starting with demo data: $e');
        _seedDemoData();
      }
    }
    notifyListeners();
  }

  Future<void> _save() async {
    await _prefs?.setString(_storageKey, jsonEncode(_toJson()));
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Map<String, dynamic> _toJson() => {
        'profile': profile.toJson(),
        'groups': groups.map((g) => g.toJson()).toList(),
        'premiumTaps': premiumTaps,
        'premiumReservations': premiumReservations,
      };

  void _fromJson(Map<String, dynamic> j) {
    profile = Member.fromJson(j['profile'] as Map<String, dynamic>);
    groups
      ..clear()
      ..addAll((j['groups'] as List).map((g) => Group.fromJson(g as Map<String, dynamic>)));
    premiumTaps
      ..clear()
      ..addAll(((j['premiumTaps'] ?? {}) as Map).cast<String, int>());
    premiumReservations
      ..clear()
      ..addAll(((j['premiumReservations'] ?? {}) as Map).cast<String, int>());
  }

  // ---------- Profile ----------

  void updateProfile({required String name, required String phone, required String duitNowId}) {
    profile
      ..name = name
      ..phone = phone
      ..duitNowId = duitNowId;
    // Keep the "me" member in every group in step with the profile.
    for (final g in groups) {
      final me = g.member(meId);
      if (me != null) {
        me
          ..name = name
          ..phone = phone
          ..duitNowId = duitNowId;
      }
    }
    _changed();
  }

  /// "You" for the current user, otherwise the member's name.
  String displayName(Group g, String memberId) {
    if (memberId == meId) return 'You';
    return g.member(memberId)?.name ?? 'Someone';
  }

  // ---------- Groups ----------

  Group? group(String id) {
    for (final g in groups) {
      if (g.id == id) return g;
    }
    return null;
  }

  Group createGroup(String name, GroupKind kind, List<Member> others) {
    final g = Group(
      id: newId(),
      name: name,
      kind: kind,
      members: [_meMember(), ...others],
    );
    groups.insert(0, g);
    _changed();
    return g;
  }

  void deleteGroup(Group g) {
    groups.remove(g);
    _changed();
  }

  void addMember(Group g, Member m) {
    g.members.add(m);
    _changed();
  }

  void updateMember(Group g, Member m, {required String name, required String phone, required String duitNowId}) {
    m
      ..name = name
      ..phone = phone
      ..duitNowId = duitNowId;
    _changed();
  }

  // ---------- Expenses and settlements ----------

  void addExpense(Group g, Expense e) {
    g.expenses.insert(0, e);
    _changed();
  }

  void deleteExpense(Group g, Expense e) {
    g.expenses.remove(e);
    _changed();
  }

  void recordSettlement(Group g, String fromId, String toId, int amountSen) {
    g.settlements.insert(
      0,
      Settlement(id: newId(), fromId: fromId, toId: toId, amountSen: amountSen, date: DateTime.now()),
    );
    _changed();
  }

  /// Your net position across all groups: (owed to you, you owe).
  (int, int) myTotals() {
    var owedToMe = 0, iOwe = 0;
    for (final g in groups) {
      final b = netBalances(g)[meId] ?? 0;
      if (b > 0) owedToMe += b;
      if (b < 0) iOwe += -b;
    }
    return (owedToMe, iOwe);
  }

  // ---------- Premium fake door ----------

  void countPremiumTap(String feature) {
    premiumTaps[feature] = (premiumTaps[feature] ?? 0) + 1;
    _changed();
  }

  void countReservation(String plan) {
    premiumReservations[plan] = (premiumReservations[plan] ?? 0) + 1;
    _changed();
  }

  Future<void> resetDemoData() async {
    premiumTaps.clear();
    premiumReservations.clear();
    _seedDemoData();
    _changed();
  }

  // ---------- Demo data ----------

  Member _meMember() => Member(
        id: meId,
        name: profile.name,
        phone: profile.phone,
        duitNowId: profile.duitNowId,
      );

  void _seedDemoData() {
    profile = Member(id: meId, name: 'Khalis', phone: '0123456789', duitNowId: '0123456789');
    groups.clear();
    final now = DateTime.now();
    DateTime daysAgo(int d) => now.subtract(Duration(days: d));

    Expense exp(String title, int sen, String payer, Map<String, int> owed, String cat, int ago,
            [SplitMode mode = SplitMode.equal]) =>
        Expense(
          id: newId(),
          title: title,
          amountSen: sen,
          payerId: payer,
          owedSen: owed,
          mode: mode,
          category: cat,
          date: daysAgo(ago),
        );

    // --- House: the house leader segment ---
    final house = Group(
      id: newId(),
      name: 'Rumah Seksyen 7',
      kind: GroupKind.house,
      members: [
        _meMember(),
        Member(id: 'aiman', name: 'Aiman', phone: '0111111111', duitNowId: '0111111111'),
        Member(id: 'hafiz', name: 'Hafiz', phone: '0122222222', duitNowId: '0122222222'),
        Member(id: 'danial', name: 'Danial', phone: '0133333333'),
      ],
    );
    final houseAll = house.members.map((m) => m.id).toList();
    house.expenses.addAll([
      exp('Groceries at Mydin', 8450, 'hafiz', splitEqually(8450, [meId, 'hafiz', 'danial']), 'Groceries', 2),
      exp('Wi-Fi (Unifi)', 12900, meId, splitEqually(12900, houseAll), 'Wi-Fi', 5),
      exp('TNB electricity', 18640, 'aiman', splitEqually(18640, houseAll), 'Utilities', 6),
      exp('Rent – December', 160000, meId, splitEqually(160000, houseAll), 'Rent', 9),
    ]);
    house.settlements.add(Settlement(id: newId(), fromId: 'aiman', toId: meId, amountSen: 40000, date: daysAgo(4)));

    // --- Trip: the trip organiser segment ---
    final trip = Group(
      id: newId(),
      name: 'Langkawi trip',
      kind: GroupKind.trip,
      members: [
        _meMember(),
        Member(id: 'aiman', name: 'Aiman', phone: '0111111111', duitNowId: '0111111111'),
        Member(id: 'hafiz', name: 'Hafiz', phone: '0122222222', duitNowId: '0122222222'),
        Member(id: 'danial', name: 'Danial', phone: '0133333333'),
        Member(id: 'irfan', name: 'Irfan', phone: '0144444444', duitNowId: '0144444444'),
      ],
    );
    final tripAll = trip.members.map((m) => m.id).toList();
    trip.expenses.addAll([
      exp('Island hopping', 25000, meId, splitEqually(25000, [meId, 'aiman', 'danial', 'irfan']), 'Activities', 12),
      exp('Seafood dinner', 18000, 'aiman', splitEqually(18000, tripAll), 'Food', 13),
      exp('Petrol and tolls', 12000, 'hafiz', splitEqually(12000, tripAll), 'Transport', 14),
      exp(
        'Homestay (3 nights)',
        60000,
        'aiman',
        splitByShares(60000, {meId: 3, 'aiman': 3, 'hafiz': 3, 'danial': 3, 'irfan': 2}),
        'Accommodation',
        14,
        SplitMode.shares,
      ),
    ]);

    // --- Club: the club treasurer segment ---
    final club = Group(
      id: newId(),
      name: 'IT Society – Raya Open House',
      kind: GroupKind.club,
      members: [
        _meMember(),
        Member(id: 'nurul', name: 'Nurul', phone: '0155555555', duitNowId: '0155555555'),
        Member(id: 'amir', name: 'Amir', phone: '0166666666'),
        Member(id: 'syafiq', name: 'Syafiq', phone: '0177777777'),
        Member(id: 'aisyah', name: 'Aisyah', phone: '0188888888'),
        Member(id: 'farah', name: 'Farah', phone: '0199999999'),
      ],
    );
    final clubAll = club.members.map((m) => m.id).toList();
    club.expenses.addAll([
      exp('T-shirts printing', 21000, 'nurul', splitEqually(21000, clubAll), 'Event', 3),
      exp('Catering – nasi lemak', 36000, meId, splitEqually(36000, clubAll), 'Food', 4),
    ]);
    club.settlements.add(Settlement(id: newId(), fromId: 'aisyah', toId: meId, amountSen: 6000, date: daysAgo(1)));

    groups.addAll([house, trip, club]);
  }
}

/// Makes [AppState] reachable from any widget with `AppScope.of(context)`.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Read without rebuilding when state changes (for callbacks).
  static AppState read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).notifier!;
}
