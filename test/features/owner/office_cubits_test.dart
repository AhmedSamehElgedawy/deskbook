import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/offices/domain/usecases/manage_office.dart';
import 'package:deskbook/features/owner/presentation/cubit/office_form_cubit.dart';
import 'package:deskbook/features/owner/presentation/cubit/owner_offices_cubit.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/usecases/get_owned_offices.dart';

import '../offices/office_fakes.dart';

Office named(String name) => Office(
  id: name,
  name: name,
  address: 'x',
  ownerId: 'ownerN',
  openingMinutes: 480,
  closingMinutes: 1200,
);

OfficeFormCubit formCubit(FakeOffices repo) =>
    OfficeFormCubit(AddOffice(repo), UpdateOffice(repo));

void main() {
  test('office list: asks for the owner\'s offices and sorts them by name; empty stays empty', () async {
    final rooms = FakeRooms(Success<List<Office>>([named('b'), named('A')]));
    final cubit = OwnerOfficesCubit(GetOwnedOffices(rooms));
    await cubit.init(owner);
    expect(rooms.askedFor, 'ownerN');
    expect(cubit.state.status, OwnerOfficesStatus.success);
    expect(cubit.state.offices.map((o) => o.name), ['A', 'b']);
    await cubit.close();

    final none = OwnerOfficesCubit(
      GetOwnedOffices(FakeRooms(const Success<List<Office>>([]))),
    );
    await none.init(owner);
    expect(none.state.status, OwnerOfficesStatus.success);
    expect(none.state.offices, isEmpty);
    await none.close();
  });

  test('office list: a failure is shown with its message', () async {
    final cubit = OwnerOfficesCubit(
      GetOwnedOffices(FakeRooms(const Fail<List<Office>>(NetworkFailure()))),
    );
    await cubit.init(owner);
    expect(cubit.state.status, OwnerOfficesStatus.failure);
    expect(cubit.state.errorMessage, 'No connection');
    await cubit.close();
  });

  test('form: adding starts at 08:00 and 20:00, editing starts at the office times', () async {
    final cubit = formCubit(FakeOffices())..start(null);
    expect(cubit.state.openingMinutes, 480);
    expect(cubit.state.closingMinutes, 1200);
    cubit.start(
      const Office(
        id: 'o1',
        name: 'x',
        address: 'y',
        ownerId: 'ownerN',
        openingMinutes: 570,
        closingMinutes: 1050,
      ),
    );
    expect(cubit.state.openingMinutes, 570);
    expect(cubit.state.closingMinutes, 1050);
    await cubit.close();
  });

  test(
    'form: add saves the typed values with the chosen times and the owner id',
    () async {
      final repo = FakeOffices();
      final cubit = formCubit(repo)..start(null);
      cubit.setOpening(9 * 60);
      cubit.setClosing(17 * 60 + 30);
      await cubit.submit(ownerId: 'ownerN', name: ' Hub ', address: 'Cairo');
      expect(cubit.state.saved, isTrue);
      expect(cubit.state.errorMessage, isNull);
      final sent = repo.added.single;
      expect(sent.id, '');
      expect(sent.ownerId, 'ownerN');
      expect(sent.name, 'Hub');
      expect(sent.openingMinutes, 540);
      expect(sent.closingMinutes, 1050);
      await cubit.close();
    },
  );

  test(
    'form: edit calls update with the office id and keeps its owner',
    () async {
      final repo = FakeOffices();
      final existing = named('Old');
      final cubit = formCubit(repo)..start(existing);
      await cubit.submit(
        existing: existing,
        ownerId: 'someoneElse',
        name: 'New',
        address: 'z',
      );
      expect(cubit.state.saved, isTrue);
      expect(repo.added, isEmpty);
      expect(repo.updated.single.id, 'Old');
      expect(repo.updated.single.ownerId, 'ownerN');
      expect(repo.updated.single.name, 'New');
      await cubit.close();
    },
  );

  test('form: a problem is shown, nothing is saved, and changing a time clears the message', () async {
    final repo = FakeOffices();
    final cubit = formCubit(repo)..start(null);
    await cubit.submit(ownerId: 'ownerN', name: '', address: 'Cairo');
    expect(cubit.state.saved, isFalse);
    expect(cubit.state.isSubmitting, isFalse);
    expect(cubit.state.errorMessage, 'Enter an office name');
    cubit.setClosing(7 * 60);
    expect(cubit.state.errorMessage, isNull);
    await cubit.submit(ownerId: 'ownerN', name: 'Hub', address: 'Cairo');
    expect(
      cubit.state.errorMessage,
      'Opening time must be earlier than closing time',
    );
    expect(repo.added, isEmpty);
    await cubit.close();
  });

  test('form: a server refusal is shown and the form stays open', () async {
    final cubit = formCubit(FakeOffices(failure: const PermissionFailure()))
      ..start(null);
    await cubit.submit(ownerId: 'ownerN', name: 'Hub', address: 'Cairo');
    expect(cubit.state.saved, isFalse);
    expect(cubit.state.isSubmitting, isFalse);
    expect(cubit.state.errorMessage, 'Not allowed');
    await cubit.close();
  });
}
