/// Simple Result type for API/service calls: success or failure with message.
sealed class Result<T> {
  const Result();
  R when<R>({
    required R Function(T data) success,
    required R Function(String message, int? statusCode) failure,
  }) {
    return switch (this) {
      Success(:final data) => success(data),
      Failure(:final message, :final statusCode) =>
        failure(message, statusCode),
      _ => throw StateError('Unknown Result subtype'),
    };
  }
}

final class Success<T> extends Result<T> {
  const Success(this.data);
  final T data;
}

final class Failure<T> extends Result<T> {
  const Failure(this.message, [this.statusCode]);
  final String message;
  final int? statusCode;
}
