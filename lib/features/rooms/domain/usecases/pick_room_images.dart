import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/room_image_picker.dart';
import '../room_image_policy.dart';

class PickedImages extends Equatable {
  const PickedImages({this.added = const [], this.skipped = 0, this.problem});

  final List<String> added;
  final int skipped;
  final String? problem;

  @override
  List<Object?> get props => [added, skipped, problem];
}

class PickRoomImages extends UseCase<PickedImages, List<String>> {
  const PickRoomImages(this._picker);

  final RoomImagePicker _picker;

  @override
  Future<Result<PickedImages>> call(List<String> current) async {
    final free = RoomImagePolicy.maxImages - current.length;
    if (free <= 0) {
      return const Fail<PickedImages>(
        ValidationFailure('A room can have at most 5 pictures'),
      );
    }
    final result = await _picker.pickImages(free);
    if (result is Fail<List<Uint8List>>) {
      return Fail<PickedImages>(result.failure);
    }
    final picked = (result as Success<List<Uint8List>>).value;

    final added = <String>[];
    var skipped = 0;
    String? problem;
    for (final bytes in picked) {
      if (added.length >= free) {
        skipped++;
        problem ??= 'A room can have at most 5 pictures';
        continue;
      }
      final tooBig = RoomImagePolicy.validate(bytes.length);
      if (tooBig != null) {
        skipped++;
        problem ??= tooBig.message;
        continue;
      }
      final text = base64Encode(bytes);
      final galleryProblem = RoomImagePolicy.validateGallery([
        ...current,
        ...added,
        text,
      ]);
      if (galleryProblem != null) {
        skipped++;
        problem ??= galleryProblem.message;
        continue;
      }
      added.add(text);
    }
    return Success<PickedImages>(
      PickedImages(added: added, skipped: skipped, problem: problem),
    );
  }
}
