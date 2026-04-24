/// App-wide non-API constants.
class AppConstants {
  AppConstants._();

  static const String appName = 'DocuMind';

  // SharedPreferences keys
  static const String tokenKey = 'auth_token';
  static const String themeModeKey = 'theme_mode';

  // Search behaviour
  static const int searchMinChars = 2;
  static const Duration searchDebounce = Duration(milliseconds: 500);

  // Detail screen polling cadence while a document is still being processed.
  static const Duration statusPollInterval = Duration(seconds: 3);

  // Allowed file extensions for upload.
  static const List<String> allowedFileExtensions = ['pdf', 'docx'];
}
