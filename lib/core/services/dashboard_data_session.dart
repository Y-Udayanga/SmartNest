import 'dart:async';

import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/development/data/repositories/development_repository.dart';
import '../../features/development/data/repositories/scoped_development_repository.dart';
import '../../features/development/data/repositories/growth_passport_repository.dart';
import '../../features/development/data/repositories/development_monthly_report_repository.dart';
import '../../features/development/data/repositories/development_recommendation_repository.dart';

/// Keeps learning records tied to the authenticated account and nursery.
class DashboardDataSession {
  DashboardDataSession(this.auth);
  final AuthRepository auth;
  String? _scope;

  void start() {
    DevelopmentRepository.instance.configureLiveMode(
      scopedRepo: ScopedDevelopmentRepository.firebase(),
      passportRepo: GrowthPassportRepository.firebase(),
      reportRepo: DevelopmentMonthlyReportRepository.firebase(),
      recommendationRepo: DevelopmentRecommendationRepository.firebase(),
    );
    auth.addListener(_sync);
    _sync();
  }

  void _sync() {
    final user = auth.currentUser;
    final scope = !auth.isLoggedIn || user == null || !user.isRoleVerified
        ? ''
        : '${user.id}:${user.nurseryId}:${user.role.id}:${user.assignedClassroomIds.join(",")}:${user.linkedStudentIds.join(",")}';
    if (_scope == scope) return;
    _scope = scope;
    DevelopmentRepository.instance.clearLiveData();
    if (scope.isNotEmpty) {
      unawaited(DevelopmentRepository.instance.loadLiveChildren());
    }
  }

  void dispose() => auth.removeListener(_sync);
}
