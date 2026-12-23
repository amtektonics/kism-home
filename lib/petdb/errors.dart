class PetDbException implements Exception {
  PetDbException(this.status, this.message, {this.retryAfter});

  final int status;
  final String message;
  final Duration? retryAfter;

  bool get isUnauthorized => status == 401;
  bool get isNotFound => status == 404;
  bool get isRateLimited => status == 429;

  @override
  String toString() => message;
}

class PetDbAuthException extends PetDbException {
  PetDbAuthException(String message) : super(401, message);
}
