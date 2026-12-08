/// Keep in sync with `pubspec.yaml` version (Flutter embeds the same string).
library;

const String kAppName = 'SPLATIK';
const String kAppVersionName = '1.0.0';
const int kAppBuildNumber = 26;
const String kAppChannel = 'release';

/// Short banner for HUD / diagnostics (no personal data).
String get kAppBuildLabel => '$kAppName $kAppVersionName ($kAppBuildNumber)';
