import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/location/geo_position.dart';
import '../../../offices/domain/office_policy.dart';
import '../../../offices/domain/usecases/manage_office.dart';
import '../../../offices/domain/usecases/pick_office_cover.dart';
import '../../../rooms/domain/entities/office.dart';

class OfficeFormState extends Equatable {
  const OfficeFormState({
    this.openingMinutes = OfficePolicy.defaultOpeningMinutes,
    this.closingMinutes = OfficePolicy.defaultClosingMinutes,
    this.isSubmitting = false,
    this.errorMessage,
    this.saved = false,
    this.pin,
    this.coverImage,
    this.isPickingCover = false,
    this.coverError,
  });

  final int openingMinutes;
  final int closingMinutes;
  final bool isSubmitting;
  final String? errorMessage;
  final bool saved;

  final GeoPosition? pin;

  final String? coverImage;

  final bool isPickingCover;

  final String? coverError;

  OfficeFormState copyWith({
    int? openingMinutes,
    int? closingMinutes,
    bool? isSubmitting,
    String? errorMessage,
    bool? saved,
    GeoPosition? pin,
    bool clearPin = false,
    String? coverImage,
    bool clearCover = false,
    bool? isPickingCover,
    String? coverError,
    bool clearCoverError = false,
    bool clearError = false,
  }) => OfficeFormState(
    openingMinutes: openingMinutes ?? this.openingMinutes,
    closingMinutes: closingMinutes ?? this.closingMinutes,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    saved: saved ?? this.saved,
    pin: clearPin ? null : (pin ?? this.pin),
    coverImage: clearCover ? null : (coverImage ?? this.coverImage),
    isPickingCover: isPickingCover ?? this.isPickingCover,
    coverError: clearCoverError ? null : (coverError ?? this.coverError),
  );

  @override
  List<Object?> get props => [
    openingMinutes,
    closingMinutes,
    isSubmitting,
    errorMessage,
    saved,
    pin,
    coverImage,
    isPickingCover,
    coverError,
  ];
}

class OfficeFormCubit extends Cubit<OfficeFormState> {
  OfficeFormCubit(
    this._addOffice,
    this._updateOffice, {
    this._pickCover,
  }) : super(const OfficeFormState());

  final AddOffice _addOffice;
  final UpdateOffice _updateOffice;
  final PickOfficeCover? _pickCover;

  void start(Office? existing) => emit(
    existing == null
        ? const OfficeFormState()
        : OfficeFormState(
            openingMinutes: existing.openingMinutes,
            closingMinutes: existing.closingMinutes,
            pin: existing.position,
            coverImage: existing.coverImage,
          ),
  );

  void setOpening(int minutes) =>
      emit(state.copyWith(openingMinutes: minutes, clearError: true));

  void setClosing(int minutes) =>
      emit(state.copyWith(closingMinutes: minutes, clearError: true));

  void setPin(GeoPosition position) =>
      emit(state.copyWith(pin: position, clearError: true));

  void clearPin() => emit(state.copyWith(clearPin: true, clearError: true));

  Future<void> pickCover() async {
    final pick = _pickCover;
    if (pick == null || state.isPickingCover) return;
    emit(state.copyWith(isPickingCover: true, clearCoverError: true));
    final result = await pick();
    if (isClosed) return;
    result.when<void>(
      onSuccess: (image) => emit(
        image == null
            ? state.copyWith(isPickingCover: false)
            : state.copyWith(isPickingCover: false, coverImage: image),
      ),
      onFailure: (failure) => emit(
        state.copyWith(isPickingCover: false, coverError: failure.message),
      ),
    );
  }

  void removeCover() =>
      emit(state.copyWith(clearCover: true, clearCoverError: true));

  Future<void> submit({
    Office? existing,
    required String ownerId,
    required String name,
    required String address,
    String city = '',
  }) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    final office = Office(
      id: existing?.id ?? '',
      name: name,
      address: address,
      ownerId: existing?.ownerId ?? ownerId,
      openingMinutes: state.openingMinutes,
      closingMinutes: state.closingMinutes,
      city: city.trim().isEmpty ? null : city.trim(),
      latitude: state.pin?.latitude,
      longitude: state.pin?.longitude,
      coverImage: state.coverImage,
    );
    final result = existing == null
        ? await _addOffice(office)
        : await _updateOffice(office);
    if (isClosed) return;
    result.when<void>(
      onSuccess: (_) => emit(state.copyWith(isSubmitting: false, saved: true)),
      onFailure: (failure) => emit(
        state.copyWith(isSubmitting: false, errorMessage: failure.message),
      ),
    );
  }
}
