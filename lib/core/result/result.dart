import 'package:equatable/equatable.dart';

import '../error/failures.dart';

sealed class Result<T> extends Equatable {
  const Result();

  R when<R>({
    required R Function(T value) onSuccess,
    required R Function(Failure failure) onFailure,
  });
}

final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;

  @override
  R when<R>({
    required R Function(T value) onSuccess,
    required R Function(Failure failure) onFailure,
  }) => onSuccess(value);

  @override
  List<Object?> get props => [value];
}

final class Fail<T> extends Result<T> {
  const Fail(this.failure);

  final Failure failure;

  @override
  R when<R>({
    required R Function(T value) onSuccess,
    required R Function(Failure failure) onFailure,
  }) => onFailure(failure);

  @override
  List<Object?> get props => [failure];
}
