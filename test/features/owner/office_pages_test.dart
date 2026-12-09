import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/di/injection_container.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/offices/domain/usecases/manage_office.dart';
import 'package:deskbook/features/owner/presentation/cubit/office_form_cubit.dart';
import 'package:deskbook/features/owner/presentation/cubit/owner_offices_cubit.dart';
import 'package:deskbook/features/owner/presentation/pages/office_form_page.dart';
import 'package:deskbook/features/owner/presentation/pages/offices_page.dart';
import 'package:deskbook/features/owner/presentation/widgets/add_office_first_view.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/usecases/get_owned_offices.dart';

import '../offices/office_fakes.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

Future<void> showOfficesPage(WidgetTester tester, List<Office> offices) async {
  final cubit = OwnerOfficesCubit(
    GetOwnedOffices(FakeRooms(Success<List<Office>>(offices))),
  );
  addTearDown(cubit.close);
  await cubit.init(owner);
  await tester.pumpWidget(
    MaterialApp(
      home: BlocProvider.value(
        value: cubit,
        child: const Scaffold(body: OfficesPage()),
      ),
    ),
  );
  await settle(tester);
}

void main() {
  tearDown(() => sl.reset());

  testWidgets(
    'office list: an owner without offices sees "Add your first office"',
    (tester) async {
      await showOfficesPage(tester, const []);
      expect(find.text('Add your first office'), findsOneWidget);
      expect(find.text('Add office'), findsOneWidget);
    },
  );

  testWidgets(
    'office list: each office shows name, location and opening hours',
    (tester) async {
      await showOfficesPage(tester, const [
        Office(
          id: 'o1',
          name: 'Zamalek hub',
          address: 'Zamalek, Cairo',
          ownerId: 'ownerN',
          openingMinutes: 480,
          closingMinutes: 1200,
        ),
      ]);
      expect(find.text('Zamalek hub'), findsOneWidget);
      expect(find.textContaining('Zamalek, Cairo'), findsOneWidget);
      expect(find.textContaining('08:00 - 20:00'), findsOneWidget);
      expect(find.text('Add your first office'), findsNothing);
    },
  );

  testWidgets(
    'office form: defaults 08:00 and 20:00, the hint, and an empty name is refused',
    (tester) async {
      final repo = FakeOffices();
      sl.registerFactory<OfficeFormCubit>(
        () => OfficeFormCubit(AddOffice(repo), UpdateOffice(repo)),
      );
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: OfficeFormPage(ownerId: 'ownerN')),
      );
      await settle(tester);
      expect(find.text('08:00'), findsOneWidget);
      expect(find.text('20:00'), findsOneWidget);
      expect(
        find.text(
          "Existing bookings are not changed. Times are shown in your device's time.",
        ),
        findsOneWidget,
      );

      final addButton = find.widgetWithText(FilledButton, 'Add office');
      await tester.ensureVisible(addButton);
      await tester.pumpAndSettle();
      await tester.tap(addButton);
      await settle(tester);
      expect(find.text('Enter an office name'), findsOneWidget);
      expect(repo.added, isEmpty);
    },
  );

  testWidgets(
    'room screens without an office show "Add an office first" with a button',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AddOfficeFirstView(ownerId: 'ownerN', onAdded: () {}),
          ),
        ),
      );
      expect(find.text('Add an office first'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Add office'), findsOneWidget);
    },
  );
}
