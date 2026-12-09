import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result', () {
    test('Success runs the success branch; equal values are equal', () {
      const result = Success<int>(5);

      final text = result.when(
        onSuccess: (value) => 'ok $value',
        onFailure: (failure) => 'failed ${failure.message}',
      );

      expect(text, 'ok 5');
      expect(result, const Success<int>(5));
    });

    test('Fail runs the failure branch; equal failures are equal', () {
      const result = Fail<int>(NetworkFailure());

      final text = result.when(
        onSuccess: (value) => 'ok $value',
        onFailure: (failure) => 'failed ${failure.message}',
      );

      expect(text, 'failed No connection');
      expect(result, const Fail<int>(NetworkFailure()));
    });
  });
}
