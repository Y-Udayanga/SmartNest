import '../../../../data/models/ai_insight_model.dart';

enum ParentHomeActivityPhase { loading, ready, permissionDenied, failure }

/// Published home suggestions with this parent's favorite and completion state.
///
/// Suggestion content is read-only. Progress is stored on the signed-in user.
class ParentHomeActivitySnapshot {
  const ParentHomeActivitySnapshot({
    required this.phase,
    this.message = '',
    this.activities = const [],
    this.featured,
  });

  const ParentHomeActivitySnapshot.loading()
    : this(phase: ParentHomeActivityPhase.loading);

  const ParentHomeActivitySnapshot.permissionDenied([
    String message =
        'Home activities are not available for the signed-in parent.',
  ]) : this(phase: ParentHomeActivityPhase.permissionDenied, message: message);

  const ParentHomeActivitySnapshot.failure([
    String message = 'Home activities could not be loaded.',
  ]) : this(phase: ParentHomeActivityPhase.failure, message: message);

  final ParentHomeActivityPhase phase;
  final String message;
  final List<HomeActivitySuggestion> activities;
  final HomeActivitySuggestion? featured;

  bool get isLoading => phase == ParentHomeActivityPhase.loading;
  bool get isReady => phase == ParentHomeActivityPhase.ready;
  bool get isPermissionDenied =>
      phase == ParentHomeActivityPhase.permissionDenied;
  bool get isFailure => phase == ParentHomeActivityPhase.failure;
}
