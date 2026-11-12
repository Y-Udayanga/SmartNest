import 'parent_summary_codec.dart';

enum ParentSummaryPhase { loading, ready, permissionDenied, failure }

/// Published observations, passport entries, and development reports.
class ParentSummarySnapshot {
  const ParentSummarySnapshot({
    required this.phase,
    this.message = '',
    this.notes = const [],
    this.reports = const [],
  });

  const ParentSummarySnapshot.loading()
    : this(phase: ParentSummaryPhase.loading);

  const ParentSummarySnapshot.permissionDenied([
    String message =
        'The child summary is not available for the signed-in parent.',
  ]) : this(phase: ParentSummaryPhase.permissionDenied, message: message);

  const ParentSummarySnapshot.failure([
    String message = 'The child summary could not be loaded.',
  ]) : this(phase: ParentSummaryPhase.failure, message: message);

  final ParentSummaryPhase phase;
  final String message;
  final List<ParentPublishedNote> notes;
  final List<ParentPublishedReport> reports;

  bool get isLoading => phase == ParentSummaryPhase.loading;
  bool get isReady => phase == ParentSummaryPhase.ready;
  bool get isPermissionDenied => phase == ParentSummaryPhase.permissionDenied;
  bool get isFailure => phase == ParentSummaryPhase.failure;
}
