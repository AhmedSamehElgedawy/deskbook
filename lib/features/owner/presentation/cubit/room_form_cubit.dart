import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../rooms/domain/entities/room.dart';
import '../../../rooms/domain/room_image_policy.dart';
import '../../../rooms/domain/usecases/manage_room.dart';
import '../../../rooms/domain/usecases/pick_room_images.dart';

class RoomFormState extends Equatable {
  const RoomFormState({
    this.isSubmitting = false,
    this.errorMessage,
    this.saved = false,
    this.images = const [],
    this.isPickingImage = false,
    this.imageError,
  });

  final bool isSubmitting;
  final String? errorMessage;
  final bool saved;

  final List<String> images;

  final bool isPickingImage;

  final String? imageError;

  RoomFormState copyWith({
    bool? isSubmitting,
    String? errorMessage,
    bool? saved,
    List<String>? images,
    bool? isPickingImage,
    String? imageError,
    bool clearError = false,
    bool clearImageError = false,
  }) => RoomFormState(
    isSubmitting: isSubmitting ?? this.isSubmitting,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    saved: saved ?? this.saved,
    images: images ?? this.images,
    isPickingImage: isPickingImage ?? this.isPickingImage,
    imageError: clearImageError ? null : (imageError ?? this.imageError),
  );

  @override
  List<Object?> get props => [
    isSubmitting,
    errorMessage,
    saved,
    images,
    isPickingImage,
    imageError,
  ];
}

class RoomFormCubit extends Cubit<RoomFormState> {
  RoomFormCubit(this._addRoom, this._updateRoom, this._pickRoomImages)
    : super(const RoomFormState());

  final AddRoom _addRoom;
  final UpdateRoom _updateRoom;
  final PickRoomImages _pickRoomImages;

  void start(List<String> existingImages) =>
      emit(RoomFormState(images: existingImages));

  Future<void> pickImages() async {
    if (state.images.length >= RoomImagePolicy.maxImages) {
      emit(
        state.copyWith(
          imageError:
              'A room can have at most ${RoomImagePolicy.maxImages} pictures',
        ),
      );
      return;
    }
    emit(state.copyWith(isPickingImage: true, clearImageError: true));
    final result = await _pickRoomImages(state.images);
    if (isClosed) return;
    result.when<void>(
      onSuccess: (picked) {
        final images = [...state.images, ...picked.added];
        if (picked.skipped == 0) {
          emit(state.copyWith(isPickingImage: false, images: images));
        } else {
          emit(
            state.copyWith(
              isPickingImage: false,
              images: images,
              imageError: _skippedMessage(picked),
            ),
          );
        }
      },
      onFailure: (failure) => emit(
        state.copyWith(isPickingImage: false, imageError: failure.message),
      ),
    );
  }

  String _skippedMessage(PickedImages picked) {
    if (picked.added.isEmpty) {
      return picked.problem ?? 'No picture could be added';
    }
    return '${picked.added.length} added. ${picked.skipped} could not be added '
        '(too large or unreadable).';
  }

  void removeImageAt(int index) {
    if (index < 0 || index >= state.images.length) return;
    final next = [...state.images]..removeAt(index);
    emit(state.copyWith(images: next, clearImageError: true));
  }

  void reorderImage(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= state.images.length) return;
    if (newIndex < 0 || newIndex >= state.images.length || newIndex == oldIndex) {
      return;
    }
    final next = [...state.images];
    final moved = next.removeAt(oldIndex);
    next.insert(newIndex, moved);
    emit(state.copyWith(images: next, clearImageError: true));
  }

  Future<void> submit({
    Room? existing,
    required String officeId,
    required String name,
    required RoomType type,
    required String capacityText,
    required String amenitiesText,
    required String priceText,
    required bool isActive,
  }) async {
    final capacity = int.tryParse(capacityText.trim());
    if (capacity == null) {
      emit(
        state.copyWith(errorMessage: 'Enter the capacity as a whole number'),
      );
      return;
    }
    final price = int.tryParse(priceText.trim());
    if (price == null) {
      emit(
        state.copyWith(errorMessage: 'Enter the price per hour as a whole number'),
      );
      return;
    }
    final amenities = amenitiesText
        .split(',')
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toList();
    emit(state.copyWith(isSubmitting: true, clearError: true));
    final images = state.images;
    final result = existing == null
        ? await _addRoom(
            Room(
              id: '',
              officeId: officeId,
              name: name.trim(),
              type: type,
              capacity: capacity,
              amenities: amenities,
              isActive: isActive,
              images: images,
              pricePerHour: price,
            ),
          )
        : await _updateRoom(
            existing.copyWith(
              name: name.trim(),
              type: type,
              capacity: capacity,
              amenities: amenities,
              isActive: isActive,
              images: images,
              pricePerHour: price,
            ),
          );
    if (isClosed) return;
    result.when<void>(
      onSuccess: (_) => emit(state.copyWith(isSubmitting: false, saved: true)),
      onFailure: (failure) => emit(
        state.copyWith(isSubmitting: false, errorMessage: failure.message),
      ),
    );
  }
}
