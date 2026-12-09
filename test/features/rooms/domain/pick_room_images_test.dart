import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_image_picker.dart';
import 'package:deskbook/features/rooms/domain/room_image_policy.dart';
import 'package:deskbook/features/rooms/domain/usecases/pick_room_images.dart';

class FakePicker implements RoomImagePicker {
  FakePicker(this.result);

  final Result<List<Uint8List>> result;
  final List<int> limits = [];

  @override
  Future<Result<List<Uint8List>>> pickImages(int limit) async {
    limits.add(limit);
    return result;
  }
}

Uint8List bytes(int length, int fill) =>
    Uint8List.fromList(List.filled(length, fill));

Future<PickedImages> pick(
  FakePicker picker, [
  List<String> current = const [],
]) async {
  final result = await PickRoomImages(picker)(current);
  return (result as Success<PickedImages>).value;
}

void main() {
  test('multi pick: asks for the free slots, adds valid pictures in order, cancel adds nothing', () async {
    final a = bytes(1000, 1);
    final b = bytes(2000, 2);
    final picker = FakePicker(Success<List<Uint8List>>([a, b]));
    final picked = await pick(picker, ['x', 'y']);
    expect(picker.limits, [3]);
    expect(picked, PickedImages(added: [base64Encode(a), base64Encode(b)]));
    expect(picked.skipped, 0);

    final cancelled = await pick(
      FakePicker(const Success<List<Uint8List>>([])),
    );
    expect(cancelled, const PickedImages());
  });

  test('multi pick: pictures that do not fit are skipped, the others are still added', () async {
    final ok = bytes(1000, 1);
    final tooBig = bytes(RoomImagePolicy.maxBytes + 1, 2);
    final empty = Uint8List(0);
    final atLimit = bytes(RoomImagePolicy.maxBytes, 3);
    final picked = await pick(
      FakePicker(Success<List<Uint8List>>([ok, tooBig, empty, atLimit])),
    );
    expect(picked.added, [
      base64Encode(ok),
      base64Encode(atLimit),
    ]);
    expect(picked.skipped, 2);
    expect(
      picked.problem,
      contains('too large'),
    );

    final none = await pick(FakePicker(Success<List<Uint8List>>([tooBig])));
    expect(none.added, isEmpty);
    expect(none.skipped, 1);
  });

  test(
    'multi pick: the 900000-character total, the 5-picture limit and failures',
    () async {
      final big = [for (var i = 1; i <= 5; i++) bytes(140000, i)];
      final picked = await pick(FakePicker(Success<List<Uint8List>>(big)));
      expect(picked.added.length, 4);
      expect(picked.skipped, 1);
      expect(picked.problem, contains('together'));

      final many = [for (var i = 1; i <= 4; i++) bytes(100, i)];
      final limited = await pick(FakePicker(Success<List<Uint8List>>(many)), [
        'a',
        'b',
        'c',
      ]);
      expect(limited.added.length, 2);
      expect(limited.skipped, 2);

      final full = FakePicker(const Success<List<Uint8List>>([]));
      final refused = await PickRoomImages(full)(List.filled(5, 'a'));
      expect((refused as Fail<PickedImages>).failure, isA<ValidationFailure>());
      expect(full.limits, isEmpty);

      final failed = await PickRoomImages(
        FakePicker(
          const Fail<List<Uint8List>>(
            UnknownFailure('Could not open the image'),
          ),
        ),
      )(const []);
      expect((failed as Fail<PickedImages>).failure, isA<UnknownFailure>());
    },
  );
}
