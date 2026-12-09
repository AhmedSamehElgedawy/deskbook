import 'dart:typed_data';

import '../../../../core/result/result.dart';

abstract class RoomImagePicker {
  Future<Result<List<Uint8List>>> pickImages(int limit);
}
