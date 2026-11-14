import 'parent_meal_codec.dart';

enum ParentMealPhase { loading, ready, permissionDenied, failure }

/// Published meals for the selected child and day.
///
/// This module never creates or updates meal documents.
class ParentMealSnapshot {
  const ParentMealSnapshot({
    required this.phase,
    this.message = '',
    this.meals = const [],
  });

  const ParentMealSnapshot.loading() : this(phase: ParentMealPhase.loading);

  const ParentMealSnapshot.permissionDenied([
    String message = 'Meal records are not available for the signed-in parent.',
  ]) : this(phase: ParentMealPhase.permissionDenied, message: message);

  const ParentMealSnapshot.failure([
    String message = 'Meal records could not be loaded.',
  ]) : this(phase: ParentMealPhase.failure, message: message);

  final ParentMealPhase phase;
  final String message;
  final List<ParentMealLog> meals;

  bool get isLoading => phase == ParentMealPhase.loading;
  bool get isReady => phase == ParentMealPhase.ready;
  bool get isPermissionDenied => phase == ParentMealPhase.permissionDenied;
  bool get isFailure => phase == ParentMealPhase.failure;
}
