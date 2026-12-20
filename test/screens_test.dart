import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kongsikita/main.dart';
import 'package:kongsikita/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Visits every screen on a small phone (360 x 780). Any layout overflow
/// throws, which fails the test.
void main() {
  testWidgets('every screen lays out on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.runAsync(state.load);
    await tester.pumpWidget(KongsiKitaApp(state: state));
    await tester.pumpAndSettle();

    Future<void> back() async {
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    Future<void> closeSheet() async {
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await tester.pumpAndSettle();
    }

    // New group screen.
    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
    expect(find.text('Create group'), findsOneWidget);
    await back();

    for (final name in ['Rumah Seksyen 7', 'Langkawi trip', 'IT Society – Raya Open House']) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();

      // Expense detail sheet.
      await tester.tap(find.textContaining(' paid · ').first);
      await tester.pumpAndSettle();
      await closeSheet();

      await tester.tap(find.text('Balances'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settle up'));
      await tester.pumpAndSettle();

      // Pay screen if you owe someone here, otherwise the reminder sheet.
      final pay = find.textContaining('Pay RM');
      if (pay.evaluate().isNotEmpty) {
        await tester.tap(pay.first);
        await tester.pumpAndSettle();
        expect(find.textContaining('Mark as settled'), findsOneWidget);
        await back();
      } else {
        await tester.tap(find.text('Remind').first);
        await tester.pumpAndSettle();
        expect(find.text('Copy message'), findsOneWidget);
        await closeSheet();
      }
      await back();
    }

    // Add expense in each split mode, and the premium sheet.
    await tester.tap(find.text('Langkawi trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Amount'), '100');
    for (final mode in ['By amount', 'By shares', 'Equally']) {
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Scan a receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Premium monthly'), findsOneWidget);
    await tester.dragUntilVisible(find.text('House plan'), find.text('Premium monthly'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(state.premiumTaps['Receipt scanning'], 1);
    await closeSheet();
    await back();
    await back();

    // Profile.
    await tester.tap(find.byTooltip('Profile and DuitNow ID'));
    await tester.pumpAndSettle();
    expect(find.text('Your DuitNow ID'), findsOneWidget);
  });
}
