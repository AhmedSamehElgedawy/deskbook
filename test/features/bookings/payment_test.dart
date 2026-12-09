import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/features/bookings/presentation/pages/booking_complete_page.dart';
import 'package:deskbook/features/bookings/presentation/pages/payment_page.dart';

import '../rooms/office_lookup_fake.dart';

class _Launcher extends StatefulWidget {
  const _Launcher();

  @override
  State<_Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<_Launcher> {
  PaymentReceipt? receipt;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async {
          final result = await Navigator.of(context).push<PaymentReceipt>(
            MaterialPageRoute(
              builder: (_) => PaymentPage(
                room: meetingRoom,
                start: DateTime(2030, 1, 5, 10),
                slotCount: 3,
                totalLabel: '225 EGP',
                processing: Duration.zero,
              ),
            ),
          );
          setState(() => receipt = result);
        },
        child: const Text('open'),
      ),
    ),
  );
}

Future<void> openPayment(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: _Launcher()));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('payment: the booking and the total are shown', (tester) async {
    await openPayment(tester);
    expect(find.text('Room 1'), findsOneWidget);
    expect(find.text('225 EGP'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Pay 225 EGP'), findsOneWidget);
  });

  testWidgets(
    'payment: empty or wrong card details are refused and the page stays',
    (tester) async {
      await openPayment(tester);
      final pay = find.widgetWithText(FilledButton, 'Pay 225 EGP');
      await tester.tap(pay);
      await tester.pumpAndSettle();
      expect(find.text('Enter the name on the card'), findsOneWidget);
      expect(find.byType(PaymentPage), findsOneWidget);
    },
  );

  testWidgets(
    'payment: with the test card the payment goes through and leaves a receipt',
    (tester) async {
      await openPayment(tester);
      await tester.tap(find.text('Use test card'));
      await tester.pump();
      final pay = find.widgetWithText(FilledButton, 'Pay 225 EGP');
      await tester.tap(pay);
      await tester.pumpAndSettle();
      expect(find.byType(PaymentPage), findsNothing);
      final state = tester.state<_LauncherState>(find.byType(_Launcher));
      expect(state.receipt, isNotNull);
      expect(state.receipt!.last4, '4242');
      expect(state.receipt!.totalLabel, '225 EGP');
      expect(state.receipt!.reference, startsWith('DB-'));
    },
  );

  testWidgets('complete: a paid booking shows the receipt', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BookingCompletePage(
          room: meetingRoom,
          start: DateTime(2030, 1, 5, 10),
          slotCount: 3,
          receipt: const PaymentReceipt(
            reference: 'DB-12345678',
            last4: '4242',
            totalLabel: '225 EGP',
          ),
        ),
      ),
    );
    expect(find.text('Payment successful'), findsOneWidget);
    expect(find.text('225 EGP'), findsOneWidget);
    expect(find.text('DB-12345678'), findsOneWidget);
    expect(find.text('•••• 4242'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Done'), findsOneWidget);
  });

  testWidgets(
    'complete: a booking without a price is only confirmed, with no payment lines',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BookingCompletePage(
            room: meetingRoom,
            start: DateTime(2030, 1, 5, 10),
            slotCount: 2,
          ),
        ),
      );
      expect(find.text('Booking confirmed'), findsOneWidget);
      expect(find.text('Paid'), findsNothing);
      expect(find.text('Reference'), findsNothing);
    },
  );
}
