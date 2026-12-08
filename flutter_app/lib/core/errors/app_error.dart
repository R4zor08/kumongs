/// Domain / platform errors surfaced through centralized handlers.
class AppError implements Exception {
  const AppError(this.message, {this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => 'AppError: $message';
}
