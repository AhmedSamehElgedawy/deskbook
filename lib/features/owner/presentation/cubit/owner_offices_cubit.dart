import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../../rooms/domain/entities/office.dart';
import '../../../rooms/domain/usecases/get_owned_offices.dart';

enum OwnerOfficesStatus { loading, success, failure }

class OwnerOfficesState extends Equatable {
  const OwnerOfficesState({
    this.status = OwnerOfficesStatus.loading,
    this.offices = const [],
    this.errorMessage,
  });

  final OwnerOfficesStatus status;
  final List<Office> offices;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, offices, errorMessage];
}

class OwnerOfficesCubit extends Cubit<OwnerOfficesState> {
  OwnerOfficesCubit(this._getOwnedOffices) : super(const OwnerOfficesState());

  final GetOwnedOffices _getOwnedOffices;

  late AppUser _owner;

  String get ownerId => _owner.id;

  Future<void> init(AppUser owner) {
    _owner = owner;
    return load();
  }

  Future<void> load({bool forceServer = false}) async {
    if (state.status != OwnerOfficesStatus.success) {
      emit(const OwnerOfficesState());
    }
    final result = forceServer
        ? await _getOwnedOffices.callFresh(_owner.id)
        : await _getOwnedOffices(_owner.id);
    if (isClosed) return;
    result.when<void>(
      onSuccess: (offices) => emit(
        OwnerOfficesState(
          status: OwnerOfficesStatus.success,
          offices: [...offices]
            ..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            ),
        ),
      ),
      onFailure: (failure) => emit(
        OwnerOfficesState(
          status: OwnerOfficesStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
