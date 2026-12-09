import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/di/injection_container.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/widgets/confirm_delete_dialog.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/offices/domain/usecases/delete_listing.dart';
import 'package:deskbook/features/offices/domain/usecases/manage_office.dart';
import 'package:deskbook/features/owner/presentation/cubit/office_form_cubit.dart';
import 'package:deskbook/features/owner/presentation/cubit/room_form_cubit.dart';
import 'package:deskbook/features/owner/presentation/pages/office_form_page.dart';
import 'package:deskbook/features/owner/presentation/pages/room_form_page.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_image_picker.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_repository.dart';
import 'package:deskbook/features/rooms/domain/usecases/manage_room.dart';
import 'package:deskbook/features/rooms/domain/usecases/pick_room_images.dart';

import '../offices/delete_fakes.dart';
import '../offices/office_fakes.dart';

class _UnusedRooms implements RoomRepository {
  @override
  Future<Result<Room>> addRoom(Room room) => throw UnimplementedError();
  @override
  Future<Result<Room>> updateRoom(Room room) => throw UnimplementedError();
  @override
  Future<Result<List<Room>>> getRooms({bool forceServer = false}) =>
      throw UnimplementedError();
  @override
  Future<Result<Office>> getOffice(String officeId) =>
      throw UnimplementedError();
  @override
  Future<Result<List<Office>>> getOwnedOffices(
    String ownerId, {
    bool forceServer = false,
  }) => throw UnimplementedError();
}

class _UnusedPicker implements RoomImagePicker {
  @override
  Future<Result<List<Uint8List>>> pickImages(int limit) =>
      throw UnimplementedError();
}

class _Harness {
  bool? popped;
  bool open = false;

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  open = true;
                  popped = await Navigator.of(context)
                      .push<bool>(MaterialPageRoute(builder: (_) => page));
                  open = false;
                },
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
}

Finder get _dialogRedButton => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.byType(FilledButton),
);

void main() {
  tearDown(() => sl.reset());

  final soon = DateTime.now().toUtc().add(const Duration(days: 2));

  void registerRoomForm(FakeRemoval removal, List<Booking> bookings) {
    final rooms = _UnusedRooms();
    sl.registerFactory<RoomFormCubit>(
      () => RoomFormCubit(
        AddRoom(rooms),
        UpdateRoom(rooms),
        PickRoomImages(_UnusedPicker()),
      ),
    );
    sl.registerLazySingleton<DeleteRoom>(
      () => DeleteRoom(
        removal,
        FakeBookingList(Success<List<Booking>>(bookings)),
      ),
    );
  }

  void registerOfficeForm(FakeRemoval removal, List<Booking> bookings) {
    final offices = FakeOffices();
    sl.registerFactory<OfficeFormCubit>(
      () => OfficeFormCubit(AddOffice(offices), UpdateOffice(offices)),
    );
    sl.registerLazySingleton<DeleteOffice>(
      () => DeleteOffice(
        removal,
        FakeBookingList(Success<List<Booking>>(bookings)),
      ),
    );
  }

  group('the confirmation box', () {
    Future<void> openBox(
      WidgetTester tester,
      void Function(bool) onResult,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async => onResult(
                    await showConfirmDeleteDialog(
                      context,
                      title: 'Delete this room?',
                      message: 'The room will be removed for everyone. This cannot be undone.',
                      name: 'Desk A',
                      detail: 'Desk · Zamalek hub',
                      confirmLabel: 'Delete room',
                    ),
                  ),
                  child: const Text('ask'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ask'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'shows the question, what is deleted, the red button and "Keep it"',
      (tester) async {
        await openBox(tester, (_) {});
        expect(find.text('Delete this room?'), findsOneWidget);
        expect(
          find.text(
            'The room will be removed for everyone. This cannot be undone.',
          ),
          findsOneWidget,
        );
        expect(find.text('Desk A'), findsOneWidget);
        expect(find.text('Desk · Zamalek hub'), findsOneWidget);
        expect(
          find.descendant(
            of: _dialogRedButton,
            matching: find.text('Delete room'),
          ),
          findsOneWidget,
        );
        expect(find.text('Keep it'), findsOneWidget);
      },
    );

    testWidgets('"Keep it" answers false, the red button answers true', (
      tester,
    ) async {
      final answers = <bool>[];
      await openBox(tester, answers.add);
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ask'));
      await tester.pumpAndSettle();
      await tester.tap(_dialogRedButton);
      await tester.pumpAndSettle();
      expect(answers, [false, true]);
    });

    testWidgets(
      'fits a small screen with a big text size and a long name without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showConfirmDeleteDialog(
                      context,
                      title: 'Delete this office?',
                      message:
                          'The office and all its rooms will be removed for everyone. '
                          'This cannot be undone.',
                      name: 'A very long office name ' * 6,
                      detail:
                          'An equally long address, Zamalek, Cairo, Egypt ' * 4,
                      confirmLabel: 'Delete office',
                    ),
                    child: const Text('ask'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('ask'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Keep it'), findsOneWidget);
      },
    );
  });

  group('edit room', () {
    testWidgets('a NEW room has no delete button', (tester) async {
      registerRoomForm(FakeRemoval(), const []);
      await _Harness().show(
        tester,
        const RoomFormPage(offices: [deskOffice], ownerId: 'ownerN'),
      );
      expect(find.text('Delete room'), findsNothing);
    });

    testWidgets(
      'delete: the button is red, the box asks first, "Keep it" deletes nothing',
      (tester) async {
        final removal = FakeRemoval();
        registerRoomForm(removal, const []);
        final harness = _Harness();
        await harness.show(
          tester,
          const RoomFormPage(
            offices: [deskOffice],
            ownerId: 'ownerN',
            existing: deskRoom,
          ),
        );

        final button = find.widgetWithText(FilledButton, 'Delete room');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        final style = tester.widget<FilledButton>(button).style!;
        expect(style.backgroundColor!.resolve({}), const Color(0xFFBA1A1A));

        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('Delete this room?'), findsOneWidget);
        expect(find.text('Desk A'), findsWidgets);
        expect(find.text('Desk · Zamalek hub'), findsOneWidget);

        await tester.tap(find.text('Keep it'));
        await tester.pumpAndSettle();
        expect(removal.deletedRooms, isEmpty);
        expect(harness.open, isTrue, reason: 'the edit screen stays open');
      },
    );

    testWidgets(
      'delete: confirming deletes the room and closes the screen with true',
      (tester) async {
        final removal = FakeRemoval();
        registerRoomForm(removal, [
          bookingEndingAt(
            'old',
            end: DateTime.now().toUtc().subtract(const Duration(days: 3)),
          ),
          bookingEndingAt('elsewhere', roomId: 'r2', end: soon),
        ]);
        final harness = _Harness();
        await harness.show(
          tester,
          const RoomFormPage(
            offices: [deskOffice],
            ownerId: 'ownerN',
            existing: deskRoom,
          ),
        );

        final button = find.widgetWithText(FilledButton, 'Delete room');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(_dialogRedButton);
        await tester.pumpAndSettle();

        expect(removal.deletedRooms, ['r1']);
        expect(harness.open, isFalse);
        expect(
          harness.popped,
          isTrue,
          reason: 'the owner list reloads when it gets true',
        );
      },
    );

    testWidgets(
      'delete: an upcoming booking stops it and says why; the screen stays open',
      (tester) async {
        final removal = FakeRemoval();
        registerRoomForm(removal, [bookingEndingAt('b1', end: soon)]);
        final harness = _Harness();
        await harness.show(
          tester,
          const RoomFormPage(
            offices: [deskOffice],
            ownerId: 'ownerN',
            existing: deskRoom,
          ),
        );

        final button = find.widgetWithText(FilledButton, 'Delete room');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(_dialogRedButton);
        await tester.pumpAndSettle();

        expect(removal.deletedRooms, isEmpty);
        expect(
          find.text(
            'This room still has 1 upcoming booking. Cancel it first, then delete.',
          ),
          findsOneWidget,
        );
        expect(harness.open, isTrue);
      },
    );
  });

  group('edit office', () {
    testWidgets('a NEW office has no delete button', (tester) async {
      registerOfficeForm(FakeRemoval(), const []);
      await _Harness().show(tester, const OfficeFormPage(ownerId: 'ownerN'));
      expect(find.text('Delete office'), findsNothing);
    });

    testWidgets(
      'delete: the box says the rooms go too; confirming deletes and closes',
      (tester) async {
        final removal = FakeRemoval();
        registerOfficeForm(removal, const []);
        final harness = _Harness();
        await harness.show(
          tester,
          const OfficeFormPage(ownerId: 'ownerN', existing: deskOffice),
        );

        final button = find.widgetWithText(FilledButton, 'Delete office');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('Delete this office?'), findsOneWidget);
        expect(find.textContaining('all its rooms'), findsOneWidget);
        expect(find.text('Zamalek, Cairo'), findsWidgets);

        await tester.tap(_dialogRedButton);
        await tester.pumpAndSettle();
        expect(removal.deletedOffices, ['o1']);
        expect(harness.open, isFalse);
        expect(harness.popped, isTrue);
      },
    );

    testWidgets('delete: an upcoming booking in any room stops it', (
      tester,
    ) async {
      final removal = FakeRemoval();
      registerOfficeForm(removal, [
        bookingEndingAt('b1', roomId: 'r9', end: soon),
      ]);
      final harness = _Harness();
      await harness.show(
        tester,
        const OfficeFormPage(ownerId: 'ownerN', existing: deskOffice),
      );

      final button = find.widgetWithText(FilledButton, 'Delete office');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(_dialogRedButton);
      await tester.pumpAndSettle();

      expect(removal.deletedOffices, isEmpty);
      expect(
        find.text(
          'This office still has 1 upcoming booking. Cancel it first, then delete.',
        ),
        findsOneWidget,
      );
      expect(harness.open, isTrue);
    });
  });
}
