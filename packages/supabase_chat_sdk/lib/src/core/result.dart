import 'exceptions.dart';

/// A Result type that represents either a success value or a failure.
/// Inspired by Rust's Result and Kotlin's Result types.
sealed class Result<T> {
  const Result();

  /// Creates a successful result with the given value.
  const factory Result.success(T value) = Success<T>;

  /// Creates a failed result with the given exception.
  const factory Result.failure(ChatException exception) = Failure<T>;

  /// Returns true if this is a success.
  bool get isSuccess => this is Success<T>;

  /// Returns true if this is a failure.
  bool get isFailure => this is Failure<T>;

  /// Returns the value if success, otherwise returns null.
  T? get valueOrNull => switch (this) {
        Success(:final value) => value,
        Failure() => null,
      };

  /// Returns the exception if failure, otherwise returns null.
  ChatException? get exceptionOrNull => switch (this) {
        Success() => null,
        Failure(:final exception) => exception,
      };

  /// Returns the value if success, otherwise throws the exception.
  T get valueOrThrow => switch (this) {
        Success(:final value) => value,
        Failure(:final exception) => throw exception,
      };

  /// Returns the value if success, otherwise returns the default value.
  T valueOr(T defaultValue) => switch (this) {
        Success(:final value) => value,
        Failure() => defaultValue,
      };

  /// Maps the success value to a new value.
  Result<R> map<R>(R Function(T value) transform) => switch (this) {
        Success(:final value) => Result.success(transform(value)),
        Failure(:final exception) => Result.failure(exception),
      };

  /// Maps the success value to a new Result.
  Result<R> flatMap<R>(Result<R> Function(T value) transform) => switch (this) {
        Success(:final value) => transform(value),
        Failure(:final exception) => Result.failure(exception),
      };

  /// Executes the callback if this is a success.
  Result<T> onSuccess(void Function(T value) callback) {
    if (this case Success(:final value)) {
      callback(value);
    }
    return this;
  }

  /// Executes the callback if this is a failure.
  Result<T> onFailure(void Function(ChatException exception) callback) {
    if (this case Failure(:final exception)) {
      callback(exception);
    }
    return this;
  }

  /// Recovers from a failure by returning a default value.
  Result<T> recover(T Function(ChatException exception) recovery) =>
      switch (this) {
        Success() => this,
        Failure(:final exception) => Result.success(recovery(exception)),
      };

  /// Pattern matches on success or failure.
  R when<R>({
    required R Function(T value) success,
    required R Function(ChatException exception) failure,
  }) =>
      switch (this) {
        Success(:final value) => success(value),
        Failure(:final exception) => failure(exception),
      };
}

/// Represents a successful result.
final class Success<T> extends Result<T> {
  final T value;

  const Success(this.value);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Success<T> && runtimeType == other.runtimeType && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Success($value)';
}

/// Represents a failed result.
final class Failure<T> extends Result<T> {
  final ChatException exception;

  const Failure(this.exception);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Failure<T> &&
          runtimeType == other.runtimeType &&
          exception == other.exception;

  @override
  int get hashCode => exception.hashCode;

  @override
  String toString() => 'Failure($exception)';
}

/// Extension to easily convert try-catch to Result.
extension ResultExtension<T> on Future<T> {
  /// Wraps the future in a Result, catching any exceptions.
  Future<Result<T>> toResult() async {
    try {
      return Result.success(await this);
    } on ChatException catch (e) {
      return Result.failure(e);
    } catch (e, st) {
      return Result.failure(
        DatabaseException('Unexpected error: $e', originalError: e, stackTrace: st),
      );
    }
  }
}

/// Helper to run a block and return a Result.
Future<Result<T>> runCatching<T>(Future<T> Function() block) async {
  try {
    return Result.success(await block());
  } on ChatException catch (e) {
    return Result.failure(e);
  } catch (e, st) {
    return Result.failure(
      DatabaseException('Unexpected error: $e', originalError: e, stackTrace: st),
    );
  }
}
