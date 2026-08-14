/// Failures from the public Matching ID status endpoint.
sealed class PublicStatusException implements Exception {
  const PublicStatusException(this.message);

  final String message;
}

class MatchingIdNotFoundException extends PublicStatusException {
  const MatchingIdNotFoundException() : super('Matching ID not found.');
}

class InvalidRequestException extends PublicStatusException {
  const InvalidRequestException() : super('Invalid request.');
}

class RateLimitedException extends PublicStatusException {
  const RateLimitedException()
      : super('Too many requests — try again later');
}

class NetworkException extends PublicStatusException {
  const NetworkException() : super('Network error');
}

class UnexpectedStatusException extends PublicStatusException {
  const UnexpectedStatusException() : super('Could not load status');
}
