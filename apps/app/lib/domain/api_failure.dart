/// Why a request to the Fic Hoard server did not give an answer to use.
sealed class ApiFailure implements Exception {
  const new();
}

/// The server answered, and the answer was no.
final class ApiError extends ApiFailure {
  const new({required this.status, required this.code, required this.message});

  /// The HTTP status (4xx, 5xx).
  final int status;

  /// The server's own short name for what went wrong (`bad_credentials`).
  final String code;

  /// The server's sentence about it, written to be shown to the reader.
  final String message;

  /// True when the sign-in this app holds is no longer good.
  bool get signedOut => status == 401 && code != 'bad_credentials';

  @override
  String toString() => 'ApiError($status $code: $message)';
}

/// No answer came: no network, a wrong address, or not a Fic Hoard server.
final class Unreachable extends ApiFailure {
  const new(this.cause, {this.status});

  final Object cause;

  /// The HTTP status, when something did answer and it was an error that
  /// was not the server's own (a proxy in front of it saying "502"): the
  /// connection is fine, and the server is not.
  final int? status;

  @override
  String toString() => 'Unreachable($cause)';
}
