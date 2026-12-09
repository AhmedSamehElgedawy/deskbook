import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/usecases/get_office.dart';
import 'package:deskbook/features/rooms/presentation/cubit/office_info_cubit.dart';

import 'office_lookup_fake.dart';

void main() {
  test('office info: loads the office of the room', () async {
    final lookup = FakeOfficeLookup(const Success<Office>(zamalekHub));
    final cubit = OfficeInfoCubit(GetOffice(lookup));
    await cubit.load('o1');
    expect(cubit.state.status, OfficeInfoStatus.success);
    expect(cubit.state.office?.name, 'Zamalek hub');
    await cubit.close();
  });

  test('office info: a failure shows its message and Retry asks again for the same office', () async {
    final lookup = FakeOfficeLookup(const Fail<Office>(NetworkFailure()));
    final cubit = OfficeInfoCubit(GetOffice(lookup));
    await cubit.load('o1');
    expect(cubit.state.status, OfficeInfoStatus.failure);
    expect(cubit.state.errorMessage, 'No connection');

    lookup.result = const Success<Office>(zamalekHub);
    await cubit.retry();
    expect(lookup.calls, 2);
    expect(cubit.state.status, OfficeInfoStatus.success);
    expect(cubit.state.office?.address, 'Zamalek, Cairo');
    await cubit.close();
  });
}
