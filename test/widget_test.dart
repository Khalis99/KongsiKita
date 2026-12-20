import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kongsikita/main.dart';
import 'package:kongsikita/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('demo flow: open a group, add an expense, see settle-up', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.runAsync(state.load);
    await tester.pumpWidget(KongsiKitaApp(state: state));
    await tester.pumpAndSettle();

    // Home shows the three demo groups.
    expect(find.text('Rumah Seksyen 7'), findsOneWidget);
    expect(find.text('Langkawi trip'), findsOneWidget);
    expect(find.text('IT Society – Raya Open House'), findsOneWidget);

    // Open the trip and add an expense split equally.
    await tester.tap(find.text('Langkawi trip'));
    await tester.pumpAndSettle();
    final before = state.groups[1].expenses.length;
    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'What was it for?'), 'Cendol');
    await tester.enterText(find.widgetWithText(TextField, 'Amount'), '25');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save expense'));
    await tester.tap(find.text('Save expense'));
    await tester.pumpAndSettle();
    expect(state.groups[1].expenses.length, before + 1);
    expect(find.text('Cendol'), findsOneWidget);

    // Settle up tab shows the simplifier.
    await tester.tap(find.text('Settle up'));
    await tester.pumpAndSettle();
    expect(find.textContaining('transfer'), findsWidgets);
  });
}
