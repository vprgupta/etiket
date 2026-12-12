class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;
  final dynamic details;

  const ApiException({
    required this.statusCode,
    required this.message,
    this.code,
    this.details,
  });

  bool get isOfflineOrNetwork => statusCode == 0 || code == 'network_error';

  String get friendlyMessage {
    if (isOfflineOrNetwork) {
      return 'Unable to reach RideSeat right now. Check your internet connection and try again.';
    }
    if (statusCode == 401) {
      return 'Your session expired. Please sign in to continue.';
    }
    if (statusCode == 403) {
      return 'You do not have permission to perform this action.';
    }
    if (statusCode == 404) {
      return 'The requested record could not be found.';
    }
    if (statusCode == 409) {
      return message;
    }
    if (statusCode >= 500) {
      return 'Our service hit a temporary problem. Please try again in a moment.';
    }
    return message;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}
