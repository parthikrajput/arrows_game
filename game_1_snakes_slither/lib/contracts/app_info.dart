/// App version shown in Settings and in problem reports. Must match the
/// `version:` line of pubspec.yaml (test/app_info_test.dart checks it).
const appVersion = '1.0.0';

/// Build number (the part after `+` in pubspec.yaml, Android's versionCode).
/// The update popup compares it with the newest build in Remote Config.
const appBuild = 1;
