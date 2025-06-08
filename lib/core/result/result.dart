/// A Result type for handling success and failure cases
sealed class Result<T> {
  const Result();
  
  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;
  
  T? get data => switch (this) {
    Success<T> success => success.data,
    Failure<T> _ => null,
  };
  
  String? get error => switch (this) {
    Success<T> _ => null,
    Failure<T> failure => failure.message,
  };
}

class Success<T> extends Result<T> {
  @override
  final T data;
  
  const Success(this.data);
  
  @override
  String toString() => 'Success($data)';
}

class Failure<T> extends Result<T> {
  final String message;
  final Exception? exception;
  
  const Failure(this.message, {this.exception});
  
  @override
  String toString() => 'Failure($message)';
}