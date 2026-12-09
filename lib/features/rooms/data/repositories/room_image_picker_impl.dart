import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/repositories/room_image_picker.dart';
import '../../domain/room_image_policy.dart';

class RoomImagePickerImpl implements RoomImagePicker {
  RoomImagePickerImpl(this._picker);

  final ImagePicker _picker;

  @override
  Future<Result<List<Uint8List>>> pickImages(int limit) async {
    try {
      final List<XFile> files;
      if (limit <= 1) {
        final file = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: RoomImagePolicy.maxWidth,
          imageQuality: RoomImagePolicy.quality,
        );
        files = file == null ? const [] : [file];
      } else {
        files = await _picker.pickMultiImage(
          maxWidth: RoomImagePolicy.maxWidth,
          imageQuality: RoomImagePolicy.quality,
          limit: limit,
        );
      }
      final bytes = <Uint8List>[];
      for (final file in files) {
        bytes.add(await file.readAsBytes());
      }
      return Success<List<Uint8List>>(bytes);
    } catch (_) {
      return const Fail<List<Uint8List>>(
        UnknownFailure('Could not open the image'),
      );
    }
  }
}
