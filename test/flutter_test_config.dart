import 'dart:async';

import 'package:smartnest/core/config/dashboard_data_policy.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Fixtures are opt-in here; app startup never enables them.
  DashboardDataPolicy.enableFixtures();
  await testMain();
}
