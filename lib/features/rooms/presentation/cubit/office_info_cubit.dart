import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/office.dart';
import '../../domain/usecases/get_office.dart';

enum OfficeInfoStatus { loading, success, failure }

class OfficeInfoState extends Equatable {
  const OfficeInfoState({
    this.status = OfficeInfoStatus.loading,
    this.office,
    this.errorMessage,
  });

  final OfficeInfoStatus status;
  final Office? office;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, office, errorMessage];
}

class OfficeInfoCubit extends Cubit<OfficeInfoState> {
  OfficeInfoCubit(this._getOffice) : super(const OfficeInfoState());

  final GetOffice _getOffice;

  String _officeId = '';

  Future<void> load(String officeId) async {
    _officeId = officeId;
    emit(const OfficeInfoState());
    final result = await _getOffice(officeId);
    if (isClosed) return;
    result.when<void>(
      onSuccess: (office) => emit(
        OfficeInfoState(status: OfficeInfoStatus.success, office: office),
      ),
      onFailure: (failure) => emit(
        OfficeInfoState(
          status: OfficeInfoStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<void> retry() => load(_officeId);
}
