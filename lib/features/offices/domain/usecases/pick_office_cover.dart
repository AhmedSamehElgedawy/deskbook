import 'dart:convert';
import 'dart:typed_data';

import '../../../../core/result/result.dart';
import '../../../rooms/domain/repositories/room_image_picker.dart';
import '../../../rooms/domain/room_image_policy.dart';

class PickOfficeCover {
  const PickOfficeCover(this._picker);

  final RoomImagePicker _picker;

  Future<Result<String?>> call() async {
    final result = await _picker.pickImages(1);
    if (result is Fail<List<Uint8List>>) return Fail<String?>(result.failure);
    final picked = (result as Success<List<Uint8List>>).value;
    if (picked.isEmpty) return const Success<String?>(null);
    final problem = RoomImagePolicy.validate(picked.first.length);
    if (problem != null) return Fail<String?>(problem);
    return Success<String?>(base64Encode(picked.first));
  }
}
