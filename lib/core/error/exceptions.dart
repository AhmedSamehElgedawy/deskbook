abstract class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class ServerException extends AppException {
  const ServerException([super.message = 'Server error']);
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'No connection']);
}

class PermissionException extends AppException {
  const PermissionException([super.message = 'Not allowed']);
}

class CacheException extends AppException {
  const CacheException([super.message = 'Local storage error']);
}
