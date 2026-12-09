import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/owner/presentation/cubit/delete_cubit.dart';

void main() {
  test('success: deleting, then deleted; the action runs once', () async {
    var calls = 0;
    final completer = Completer<Result<void>>();
    final cubit = DeleteCubit(() {
      calls++;
      return completer.future;
    });
    final first = cubit.delete();
    expect(cubit.state.isDeleting, isTrue);
    await cubit.delete();
    expect(calls, 1);
    completer.complete(const Success<void>(null));
    await first;
    expect(cubit.state.deleted, isTrue);
    expect(cubit.state.isDeleting, isFalse);
    expect(cubit.state.errorMessage, isNull);
    await cubit.close();
  });

  test('failure: the message is kept, nothing is deleted, and it can be tried again', () async {
    var succeed = false;
    final cubit = DeleteCubit(
      () async => succeed
          ? const Success<void>(null)
          : const Fail<void>(
              ValidationFailure('This room still has 1 upcoming booking.'),
            ),
    );
    await cubit.delete();
    expect(cubit.state.deleted, isFalse);
    expect(cubit.state.isDeleting, isFalse);
    expect(cubit.state.errorMessage, 'This room still has 1 upcoming booking.');
    succeed = true;
    await cubit.delete();
    expect(cubit.state.deleted, isTrue);
    expect(cubit.state.errorMessage, isNull);
    await cubit.close();
  });

  test('closing the cubit while the delete runs does not throw', () async {
    final completer = Completer<Result<void>>();
    final cubit = DeleteCubit(() => completer.future);
    final running = cubit.delete();
    await cubit.close();
    completer.complete(const Success<void>(null));
    await running;
  });
}
