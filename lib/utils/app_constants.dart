/// App-wide string and numeric constants.

class AppConstants {
  AppConstants._(); // prevent instantiation

  static const String appName = 'TransitFlow';
  static const String appSubtitle = 'Real-Time Bus Tracking System';
  static const String appVersion = '1.0.0';

  // User roles
  static const String roleStudent = 'student';
  static const String roleDriver = 'driver';
  static const String roleAdmin = 'admin';

  // Shared preferences keys (for future use)
  static const String prefRememberMe = 'remember_me';
  static const String prefUserEmail = 'user_email';
  static const String prefUserRole = 'user_role';
  static const String prefAuthToken = 'auth_token';
}
