import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trade_app_021/app/di/app_dependencies.dart';
import 'package:trade_app_021/main.dart';

void main() {
  testWidgets('end-to-end market, watchlist, buy order, and holdings flow', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final deps = await AppDependencies.bootstrap();
    // Pause background periodic timers so pumpAndSettle completes deterministically.
    deps.marketFeedRepository.pause();

    await tester.pumpWidget(TradeApp(dependencies: deps));
    await tester.pumpAndSettle();

    // 1. Live Market displays canonical stocks.
    expect(find.text('Live Market'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('TCS'), findsOneWidget);

    // 2. Switch to Watchlists tab and tap RELIANCE to open Buy/Sell Ticket.
    await tester.tap(find.text('Watchlists'));
    await tester.pumpAndSettle();
    expect(find.text('Nifty Core (5)'), findsOneWidget);

    await tester.tap(find.text('RELIANCE').first);
    await tester.pumpAndSettle();
    expect(find.text('Order Ticket'), findsOneWidget);

    // 3. Inline validation blocks fractional quantity.
    final qtyField = find.byType(TextField);
    await tester.enterText(qtyField, '1.5');
    await tester.pump();
    expect(find.text('Fractional quantities are not allowed'), findsOneWidget);

    // 4. Inline validation blocks order value exceeding ₹5,00,000 balance.
    await tester.enterText(qtyField, '500');
    await tester.pump();
    expect(find.textContaining('Insufficient balance'), findsOneWidget);

    // 5. Valid quantity executes Buy order and navigates to confirmation.
    await tester.enterText(qtyField, '2');
    await tester.pump();
    await tester.tap(find.textContaining('BUY RELIANCE'));
    await tester.pumpAndSettle();

    expect(find.text('Order Executed'), findsOneWidget);
    expect(find.text('BUY Order Complete'), findsOneWidget);

    // 6. Navigate to Holdings and verify RELIANCE position appears.
    await tester.tap(find.text('View Holdings'));
    await tester.pumpAndSettle();
    expect(find.text('TOTAL P&L'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);

    // 7. Create a new watchlist via dialog and ensure clean disposal without crash.
    await tester.tap(find.text('Watchlists'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    expect(find.text('New Watchlist'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Banking');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Banking (0)'), findsOneWidget);
    expect(find.text('Banking is empty'), findsOneWidget);
  });
}
