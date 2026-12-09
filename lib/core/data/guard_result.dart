import '../error/exceptions.dart';
import '../error/failures.dart';
import '../result/result.dart';

Failure failureFromException(AppException e) {
  if (e is NetworkException) return NetworkFailure(e.message);
  if (e is PermissionException) return PermissionFailure(e.message);
  if (e is CacheException) return CacheFailure(e.message);
  return ServerFailure(e.message);
}

Future<Result<T>> guardResult<T>(Future<T> Function() action) async {
  try {
    return Success<T>(await action());
  } on AppException catch (e) {
    return Fail<T>(failureFromException(e));
  } catch (_) {
    return Fail<T>(const UnknownFailure());
  }
}
