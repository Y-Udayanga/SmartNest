import '../../../../data/models/meal_model.dart';
import '../dashboard/parent_dashboard_codec.dart';
import '../models/parent_directory_record.dart';

const int parentMealReadLimit = 12;

/// One published meal plus produce named by staff, not guessed from labels.
class ParentMealLog {
  const ParentMealLog({required this.record, this.produce = const []});

  final MealRecord record;
  final List<String> produce;
}

/// Published meals for one child and one calendar day.
///
/// A free-text teacher note never becomes a consumption status, a water
/// total, or a produce list. Missing photos stay null.
ParentMealLog? decodeParentMeal({
  required ParentDashboardDocument document,
  required String studentId,
  required String nurseryId,
  required String day,
  MealType? mealType,
}) {
  final data = document.data;
  if (readOptionalString(data['publicationStatus']) != 'published') {
    return null;
  }
  if (readOptionalString(data['studentId']) != studentId.trim()) return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  if (_dayKey(data['date']) != day.trim()) return null;

  final type = parentMealType(data['mealType']);
  if (type == null) return null;
  if (mealType != null && type != mealType) return null;

  final parsedDay = _date(day);
  if (parsedDay == null) return null;

  return ParentMealLog(
    produce: _labels(data['fruitsAndVegetables'], data['produce'], max: 12),
    record: MealRecord(
      id: document.id,
      childId: studentId.trim(),
      date: parsedDay,
      mealType: type,
      time: readOptionalString(data['time']) ?? 'Time not recorded',
      foodItems: _labels(data['foodItems'], data['menuItems'], max: 12),
      foodDescription: readOptionalString(data['foodDescription']) ?? '',
      imageReference: parentMealImageReference(data['imageReference']),
      illustrationEmoji: _emoji(data['illustrationEmoji']),
      consumptionStatus: parentMealConsumption(data['consumptionStatus']),
      teacherNote: readOptionalString(data['teacherNote']),
      waterIntakeMl: _water(data['waterIntakeMl']),
      foodGroups: _labels(data['foodGroups'], null, max: 8),
    ),
  );
}

/// Canonical meal type. Unknown labels are not guessed into a slot.
MealType? parentMealType(dynamic raw) {
  switch (_token(raw)) {
    case 'breakfast':
      return MealType.breakfast;
    case 'morningsnack':
    case 'morning_snack':
      return MealType.morningSnack;
    case 'lunch':
      return MealType.lunch;
    case 'afternoonsnack':
    case 'afternoon_snack':
      return MealType.afternoonSnack;
    default:
      return null;
  }
}

String parentMealTypeName(MealType type) {
  switch (type) {
    case MealType.breakfast:
      return 'breakfast';
    case MealType.morningSnack:
      return 'morningSnack';
    case MealType.lunch:
      return 'lunch';
    case MealType.afternoonSnack:
      return 'afternoonSnack';
  }
}

/// Staff status only. A sentence such as "finished everything" stays unrecorded.
MealConsumptionStatus parentMealConsumption(dynamic raw) {
  switch (_token(raw)) {
    case 'all':
    case 'ateall':
    case 'ate_all':
      return MealConsumptionStatus.all;
    case 'most':
    case 'atemost':
    case 'ate_most':
      return MealConsumptionStatus.most;
    case 'some':
    case 'atesome':
    case 'ate_some':
      return MealConsumptionStatus.some;
    case 'none':
    case 'untouched':
      return MealConsumptionStatus.none;
    default:
      return MealConsumptionStatus.notRecorded;
  }
}

/// Keeps an http(s) photo reference. Null, blank, and other schemes stay null.
String? parentMealImageReference(dynamic raw) {
  final value = readOptionalString(raw);
  if (value == null) return null;
  final lower = value.toLowerCase();
  if (lower.startsWith('https://') || lower.startsWith('http://')) return value;
  return null;
}

/// Allergens and diet notes from the authorized student profile only.
///
/// An absent list is "Not recorded". This does not turn a missing field into
/// "no allergies".
DietaryProfile parentDietFromProfile(Map<String, dynamic>? profile) {
  final data = profile ?? const <String, dynamic>{};
  return DietaryProfile(
    allergies: _diet(data['allergies'], data['allergy']),
    dietaryRestrictions: _diet(
      data['dietaryRestrictions'],
      data['restrictions'],
    ),
    foodPreferences: _diet(data['foodPreferences'], data['preferences']),
  );
}

/// Totals copied from published fields. Food names are not scanned.
DailyNutritionSummary parentPublishedMealSummary({
  required DateTime date,
  required String childId,
  required List<ParentMealLog> meals,
}) {
  var water = 0;
  final groups = <String>[];
  final produce = <String>[];
  for (final meal in meals) {
    water += meal.record.waterIntakeMl;
    for (final group in meal.record.foodGroups) {
      if (!groups.contains(group)) groups.add(group);
    }
    for (final item in meal.produce) {
      if (!produce.contains(item)) produce.add(item);
    }
  }
  return DailyNutritionSummary(
    date: date,
    childId: childId,
    totalWaterMl: water,
    fruitsAndVegetables: List<String>.unmodifiable(produce),
    foodGroupsOffered: List<String>.unmodifiable(groups),
    eatingObservations: meals.isEmpty
        ? 'No published meal entries for this day.'
        : 'Published meal entries only. Consumption is the staff status, not a calculated intake.',
    mealsCount: meals.length,
    overallAppetite: 'Not calculated',
  );
}

TeacherMealObservation? parentPublishedMealNote({
  required List<ParentMealLog> meals,
  required String teacherName,
  required DateTime date,
}) {
  final notes = <String>[];
  for (final meal in meals) {
    final note = meal.record.teacherNote?.trim();
    if (note == null || note.isEmpty || notes.contains(note)) continue;
    notes.add(note);
  }
  if (notes.isEmpty) return null;
  final name = teacherName.trim().isEmpty ? 'Teacher' : teacherName.trim();
  return TeacherMealObservation(
    teacherName: name,
    teacherAvatarEmoji: '👩‍🏫',
    teacherRole: 'Published meal note',
    date: date,
    comment: notes.join(' '),
  );
}

List<ParentMealLog> keepParentMeals(
  List<ParentMealLog> meals, {
  required String studentId,
  required String day,
  MealType? mealType,
}) {
  final kept = meals.where((meal) {
    if (meal.record.childId != studentId.trim()) return false;
    if (parentDashboardDayKey(meal.record.date) != day.trim()) return false;
    if (mealType != null && meal.record.mealType != mealType) return false;
    return true;
  }).toList();
  kept.sort(
    (a, b) =>
        _mealOrder(a.record.mealType).compareTo(_mealOrder(b.record.mealType)),
  );
  if (kept.length <= parentMealReadLimit) {
    return List<ParentMealLog>.unmodifiable(kept);
  }
  return List<ParentMealLog>.unmodifiable(kept.take(parentMealReadLimit));
}

int _mealOrder(MealType type) {
  switch (type) {
    case MealType.breakfast:
      return 0;
    case MealType.morningSnack:
      return 1;
    case MealType.lunch:
      return 2;
    case MealType.afternoonSnack:
      return 3;
  }
}

String? _dayKey(dynamic raw) {
  if (raw is DateTime) return parentDashboardDayKey(raw);
  final text = readOptionalString(raw);
  if (text == null || text.length < 10) return null;
  final day = text.substring(0, 10);
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)) return null;
  return day;
}

DateTime? _date(String day) {
  final parts = day.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final date = int.tryParse(parts[2]);
  if (year == null || month == null || date == null) return null;
  final parsed = DateTime(year, month, date);
  if (parsed.year != year || parsed.month != month || parsed.day != date) {
    return null;
  }
  return parsed;
}

String _token(dynamic raw) {
  final text = readOptionalString(raw);
  if (text == null) return '';
  return text.replaceAll(RegExp(r'[\s-]'), '').toLowerCase();
}

int _water(dynamic raw) {
  if (raw is! num) return 0;
  final value = raw.round();
  if (value < 0 || value > 2000) return 0;
  return value;
}

String _emoji(dynamic raw) {
  final text = readOptionalString(raw);
  if (text == null) return '🥗';
  return text;
}

List<String> _labels(dynamic primary, dynamic fallback, {required int max}) {
  final first = _strings(primary);
  final values = first.isEmpty ? _strings(fallback) : first;
  if (values.length <= max) return values;
  return List<String>.unmodifiable(values.take(max));
}

List<String> _diet(dynamic primary, dynamic fallback) {
  final values = _labels(primary, fallback, max: 8);
  if (values.isEmpty) return const ['Not recorded'];
  return values;
}

List<String> _strings(dynamic raw) {
  if (raw is! List) return const [];
  final values = <String>[];
  for (final item in raw) {
    if (item is! String) continue;
    final value = item.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (value.isEmpty || values.contains(value)) continue;
    values.add(value.length <= 80 ? value : value.substring(0, 80));
  }
  return List<String>.unmodifiable(values);
}
