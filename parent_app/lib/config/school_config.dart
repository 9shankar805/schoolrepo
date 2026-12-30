class SchoolConfig {
  static const String appName = String.fromEnvironment(
    'SCHOOL_NAME',
    defaultValue: 'NSHLMS Parent App',
  );

  static const String apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://nshlms.com/api',
  );

  static const int schoolId = int.fromEnvironment(
    'SCHOOL_ID',
    defaultValue: 0,
  );

  static const String logoAsset = String.fromEnvironment(
    'LOGO_ASSET',
    defaultValue: 'assets/icons/icon.jpg',
  );
}
