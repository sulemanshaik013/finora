class AppException implements Exception {
  final String message;
  final String? code;

  AppException(this.message, [this.code]);

  @override
  String toString() => 'AppException: [$code] $message';
}

class DatabaseException extends AppException {
  DatabaseException(super.message, [super.code]);
}

class ParseException extends AppException {
  ParseException(super.message, [super.code]);
}
