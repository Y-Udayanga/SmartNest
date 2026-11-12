import '../../../../data/models/meal_model.dart';
import '../models/parent_dashboard_subject.dart';
import '../sources/directory_read.dart';
import 'parent_meal_codec.dart';

/// Read-only meals for one authorized child.
///
/// Implementations must not create, update, or delete meal documents.
abstract class ParentMealGateway {
  Stream<DirectoryRead<List<ParentMealLog>>> watchMeals({
    required ParentDashboardSubject subject,
    required String day,
    MealType? mealType,
  });
}
