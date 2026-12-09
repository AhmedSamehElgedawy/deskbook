import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/di/injection_container.dart';
import 'package:deskbook/core/format/time_format.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/bookings/domain/usecases/cancel_booking.dart';
import 'package:deskbook/features/bookings/domain/usecases/get_bookings.dart';
import 'package:deskbook/features/bookings/presentation/cubit/my_bookings_cubit.dart';
import 'package:deskbook/features/bookings/presentation/pages/booking_details_page.dart';
import 'package:deskbook/features/bookings/presentation/pages/my_bookings_page.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/usecases/get_office.dart';
import 'package:deskbook/features/rooms/presentation/cubit/office_info_cubit.dart';

import '../auth/fake_auth_repository.dart';
import '../rooms/office_lookup_fake.dart';
import 'booking_fakes.dart';

Future<MyBookingsCubit> cubitFor(FakeBookings repo) async {
  final lookup = FakeOfficeLookup(const Success<Office>(zamalekHub));
  sl.registerFactory<OfficeInfoCubit>(() => OfficeInfoCubit(GetOffice(lookup)));
  final cubit = MyBookingsCubit(
    GetMyBookings(repo),
    CancelBooking(repo, lookup),
  );
  await cubit.init(userAccount);
  cubit.setRooms(const [meetingRoom]);
  return cubit;
}

Future<void> openDetails(
  WidgetTester tester,
  MyBookingsCubit cubit,
  Booking booking,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BlocProvider.value(
                    value: cubit,
                    child: BookingDetailsPage(
                      booking: booking,
                      room: cubit.state.rooms[booking.roomId],
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => sl.reset());

  test(
    'cancel returns true after a cancellation and false when it is refused',
    () async {
      final upcomingBooking = upcoming();
      final repo = FakeBookings([upcomingBooking, past()]);
      final cubit = await cubitFor(repo);
      expect(await cubit.cancel(upcomingBooking), isTrue);
      expect(repo.cancelled, [upcomingBooking]);

      expect(await cubit.cancel(past()), isFalse);
      expect(repo.cancelled.length, 1);
      await cubit.close();
    },
  );

  test('the list knows the room of each booking (name and details)', () async {
    final cubit = await cubitFor(FakeBookings([upcoming()]));
    expect(cubit.state.roomName('r1'), 'Room 1');
    expect(cubit.state.rooms['r1']?.capacity, 6);
    expect(cubit.state.roomName('unknown'), 'Room');
    await cubit.close();
  });

  testWidgets(
    'details: room, capacity, amenities, office, date, time and status are shown',
    (tester) async {
      final booking = upcoming();
      final cubit = await cubitFor(FakeBookings([booking]));
      addTearDown(cubit.close);
      await openDetails(tester, cubit, booking);

      expect(find.text('Booking details'), findsOneWidget);
      expect(find.text('Room 1'), findsOneWidget);
      expect(find.text('Meeting room · up to 6 people'), findsOneWidget);
      expect(find.text('wifi, projector'), findsOneWidget);
      expect(find.text('Zamalek hub'), findsOneWidget);
      expect(find.text('Zamalek, Cairo'), findsOneWidget);
      expect(find.text(formatDay(booking.startTime)), findsOneWidget);
      expect(
        find.text(
          '${formatTime(booking.startTime)}-${formatTime(booking.endTime)} (1 h 30 min)',
        ),
        findsOneWidget,
      );
      expect(find.text('Confirmed'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Cancel booking'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'details: "View room" opens the room page, where the room can be booked',
    (tester) async {
      final booking = upcoming();
      final cubit = await cubitFor(FakeBookings([booking]));
      addTearDown(cubit.close);
      await openDetails(tester, cubit, booking);

      await tester.ensureVisible(
        find.widgetWithText(OutlinedButton, 'View room'),
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'View room'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(FilledButton, 'Book this room'),
        findsOneWidget,
      );
    },
  );

  testWidgets('details: no "View room" button when the room is not known', (
    tester,
  ) async {
    final booking = upcoming();
    final cubit = await cubitFor(FakeBookings([booking]));
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: BookingDetailsPage(booking: booking),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'View room'), findsNothing);
  });

  testWidgets('details: a cancelled or finished booking has no Cancel button', (
    tester,
  ) async {
    final cancelled = upcoming(status: BookingStatus.cancelled);
    final cubit = await cubitFor(FakeBookings([cancelled]));
    addTearDown(cubit.close);
    await openDetails(tester, cubit, cancelled);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Cancel booking'), findsNothing);
  });

  testWidgets(
    'details: a finished booking says Completed and cannot be cancelled',
    (tester) async {
      final finished = past();
      final cubit = await cubitFor(FakeBookings([finished]));
      addTearDown(cubit.close);
      await openDetails(tester, cubit, finished);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Cancel booking'), findsNothing);
    },
  );

  testWidgets('details: "Keep it" cancels nothing and the screen stays', (
    tester,
  ) async {
    final booking = upcoming();
    final repo = FakeBookings([booking]);
    final cubit = await cubitFor(repo);
    addTearDown(cubit.close);
    await openDetails(tester, cubit, booking);

    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Cancel booking'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel booking'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel this booking?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Keep it'));
    await tester.pumpAndSettle();
    expect(repo.cancelled, isEmpty);
    expect(find.text('Booking details'), findsOneWidget);
  });

  testWidgets('details: confirming cancels the booking and closes the screen', (
    tester,
  ) async {
    final booking = upcoming();
    final repo = FakeBookings([booking]);
    final cubit = await cubitFor(repo);
    addTearDown(cubit.close);
    await openDetails(tester, cubit, booking);

    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Cancel booking'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel booking'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel booking'),
      ),
    );
    await tester.pumpAndSettle();
    expect(repo.cancelled, [booking]);
    expect(find.text('Booking details'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('the Bookings tab: tapping a booking opens its details', (
    tester,
  ) async {
    final booking = upcoming();
    final cubit = await cubitFor(FakeBookings([booking]));
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const Scaffold(body: MyBookingsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Booking details'), findsNothing);
    await tester.tap(find.text('Room 1'));
    await tester.pumpAndSettle();
    expect(find.text('Booking details'), findsOneWidget);
    expect(find.text('Zamalek hub'), findsOneWidget);
  });

  testWidgets(
    'details: a priced room shows the price and the estimated total (current price)',
    (tester) async {
      final booking = upcoming();
      final cubit = await cubitFor(FakeBookings([booking]));
      addTearDown(cubit.close);
      cubit.setRooms([meetingRoom.copyWith(pricePerHour: 150)]);
      await openDetails(tester, cubit, booking);
      expect(find.text('150 EGP / hour'), findsOneWidget);
      expect(find.text('Estimated total (current price)'), findsOneWidget);
      expect(find.text('225 EGP'), findsOneWidget);
    },
  );

  testWidgets('details: a room without a price shows no price and no total', (
    tester,
  ) async {
    final booking = upcoming();
    final cubit = await cubitFor(FakeBookings([booking]));
    addTearDown(cubit.close);
    await openDetails(tester, cubit, booking);
    expect(find.text('Estimated total (current price)'), findsNothing);
  });
}
