import 'package:flutter/foundation.dart';

/// Production dashboards never fall back to fixture records.
class DashboardDataPolicy {
  DashboardDataPolicy._();

  static bool _useFixtures = false;
  static bool get useFixtures => _useFixtures;

  @visibleForTesting
  static void enableFixtures() => _useFixtures = true;

  @visibleForTesting
  static void disableFixtures() => _useFixtures = false;
}
