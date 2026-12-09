import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';

class DeleteState extends Equatable {
  const DeleteState({
    this.isDeleting = false,
    this.errorMessage,
    this.deleted = false,
  });

  final bool isDeleting;

  final String? errorMessage;

  final bool deleted;

  @override
  List<Object?> get props => [isDeleting, errorMessage, deleted];
}

class DeleteCubit extends Cubit<DeleteState> {
  DeleteCubit(this._action) : super(const DeleteState());

  final Future<Result<void>> Function() _action;

  Future<void> delete() async {
    if (state.isDeleting) return;
    emit(const DeleteState(isDeleting: true));
    final result = await _action();
    if (isClosed) return;
    result.when<void>(
      onSuccess: (_) => emit(const DeleteState(deleted: true)),
      onFailure: (failure) => emit(DeleteState(errorMessage: failure.message)),
    );
  }
}
