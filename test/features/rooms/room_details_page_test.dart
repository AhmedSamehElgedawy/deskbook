import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/di/injection_container.dart';
import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';
import 'package:deskbook/features/rooms/domain/usecases/get_office.dart';
import 'package:deskbook/features/rooms/presentation/cubit/office_info_cubit.dart';
import 'package:deskbook/features/rooms/presentation/pages/room_details_page.dart';

import 'office_lookup_fake.dart';

Future<void> showDetails(
  WidgetTester tester,
  Room room,
  FakeOfficeLookup lookup,
) async {
  sl.registerFactory<OfficeInfoCubit>(() => OfficeInfoCubit(GetOffice(lookup)));
  await tester.pumpWidget(MaterialApp(home: RoomDetailsPage(room: room)));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => sl.reset());

  testWidgets(
    'details: room fields and the office (name, address, hours) are shown',
    (tester) async {
      await showDetails(
        tester,
        meetingRoom,
        FakeOfficeLookup(const Success<Office>(zamalekHub)),
      );
      expect(find.text('Room 1'), findsWidgets);
      expect(find.text('Meeting room · up to 6 people'), findsOneWidget);
      expect(find.text('wifi'), findsOneWidget);
      expect(find.text('projector'), findsOneWidget);
      expect(find.text('Zamalek hub'), findsOneWidget);
      expect(find.text('Zamalek, Cairo'), findsOneWidget);
      expect(
        find.text("Open 08:00 - 20:00 (your device's time)"),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilledButton, 'Book this room'),
        findsOneWidget,
      );
    },
  );

  testWidgets('details: a room without amenities says so', (tester) async {
    await showDetails(
      tester,
      meetingRoom.copyWith(amenities: const []),
      FakeOfficeLookup(const Success<Office>(zamalekHub)),
    );
    expect(find.text('No amenities listed'), findsOneWidget);
  });

  testWidgets('details: when the office cannot be loaded, Retry loads it', (
    tester,
  ) async {
    final lookup = FakeOfficeLookup(const Fail<Office>(NetworkFailure()));
    await showDetails(tester, meetingRoom, lookup);
    expect(find.text('No connection'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Book this room'), findsOneWidget);

    lookup.result = const Success<Office>(zamalekHub);
    final retry = find.widgetWithText(TextButton, 'Retry');
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('Zamalek hub'), findsOneWidget);
    expect(find.text('No connection'), findsNothing);
  });

  testWidgets('details: a room with a price shows it', (tester) async {
    await showDetails(
      tester,
      meetingRoom.copyWith(pricePerHour: 150),
      FakeOfficeLookup(const Success<Office>(zamalekHub)),
    );
    expect(find.text('150 EGP / hour'), findsOneWidget);
  });

  testWidgets('details: a room without a price shows no price line', (
    tester,
  ) async {
    await showDetails(
      tester,
      meetingRoom,
      FakeOfficeLookup(const Success<Office>(zamalekHub)),
    );
    expect(find.textContaining('EGP'), findsNothing);
  });
}
