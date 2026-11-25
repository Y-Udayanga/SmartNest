import 'package:flutter/foundation.dart';

import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../domain/ai_account_session.dart';
import '../../domain/ai_audience_context.dart';

/// In-session activity form. Nothing here is saved to a child profile.
class AIActivitySession extends ChangeNotifier {
  AIActivitySession._();

  static final AIActivitySession instance = AIActivitySession._();

  static const List<String> ageBands = [
    '2–3 years',
    '3–4 years',
    '4–5 years',
    '5–6 years',
  ];
  static const List<String> categories = [
    'Creativity',
    'Language',
    'Early Mathematics',
    'Motor Skills',
    'Nature',
    'Music',
    'Social Skills',
    'Sensory Exploration',
  ];
  static const List<String> locations = ['Home', 'Classroom', 'Outdoors'];
  static const List<String> durations = [
    '5–10 minutes',
    '10–15 minutes',
    '15–30 minutes',
    '30–45 minutes',
  ];
  static const List<String> materialChoices = [
    'Paper',
    'Crayons',
    'Blocks',
    'Books',
    'Balls',
    'Recycled Materials',
    'Natural Objects',
    'No Special Materials',
  ];
  static const List<String> groupSizes = ['1', '2–4', '5–8', 'Whole class'];

  String ageBand = '3–4 years';
  String category = 'Creativity';
  String location = 'Home';
  String duration = '10–15 minutes';
  String children = '1';
  String preferences = '';
  final Set<String> materials = {'Paper', 'Crayons'};
  bool ready = false;

  void ensureReady() {
    if (ready) return;
    final role = AIAudienceContext.role;
    ageBand = _ageForRole(role);
    category = 'Creativity';
    duration = '10–15 minutes';
    materials
      ..clear()
      ..addAll(
        role == UserRole.teacher ? ['Paper', 'Blocks'] : ['Paper', 'Crayons'],
      );
    if (role == UserRole.teacher) {
      location = 'Classroom';
      children = '5–8';
    } else {
      location = 'Home';
      children = '1';
    }
    ready = true;
    notifyListeners();
  }

  void selectAge(String value) {
    ageBand = value;
    notifyListeners();
  }

  void selectCategory(String value) {
    category = value;
    notifyListeners();
  }

  void selectLocation(String value) {
    location = value;
    notifyListeners();
  }

  void selectDuration(String value) {
    duration = value;
    notifyListeners();
  }

  void selectChildren(String value) {
    children = value;
    notifyListeners();
  }

  void setPreferences(String value) {
    preferences = value;
    notifyListeners();
  }

  void applyStored(Map<String, String> parameters) {
    final age = parameters['ageBand'];
    if (age != null && ageBands.contains(age)) ageBand = age;
    final nextCategory = parameters['category'];
    if (nextCategory != null && categories.contains(nextCategory)) {
      category = nextCategory;
    }
    final nextLocation = parameters['location'];
    if (nextLocation != null && locations.contains(nextLocation)) {
      location = nextLocation;
    }
    final nextDuration = parameters['duration'];
    if (nextDuration != null && durations.contains(nextDuration)) {
      duration = nextDuration;
    }
    final nextChildren = parameters['children'];
    if (nextChildren != null && groupSizes.contains(nextChildren)) {
      children = nextChildren;
    }
    final storedMaterials = parameters['materials'];
    if (storedMaterials != null && storedMaterials.isNotEmpty) {
      final chosen = storedMaterials
          .split(',')
          .map((item) => item.trim())
          .where(materialChoices.contains)
          .toList();
      if (chosen.isNotEmpty) {
        materials
          ..clear()
          ..addAll(chosen);
      }
    }
    notifyListeners();
  }

  void toggleMaterial(String value) {
    if (value == 'No Special Materials') {
      materials
        ..clear()
        ..add(value);
    } else {
      materials.remove('No Special Materials');
      if (materials.contains(value)) {
        materials.remove(value);
      } else {
        materials.add(value);
      }
    }
    notifyListeners();
  }

  static String _ageForRole(UserRole? role) {
    if (role == UserRole.teacher) {
      final label = MockTeacherRepository.instance.currentClassroom.ageGroup
          .toLowerCase();
      if (label.contains('2')) return '2–3 years';
      if (label.contains('4 - 5') || label.contains('4-5')) return '4–5 years';
      if (label.contains('5')) return '5–6 years';
      return '3–4 years';
    }
    if (role == UserRole.parent) {
      if (!AiAccountSession.instance.isDemonstration) return '3–5 years';
      final user = MockAuthRepository.instance.currentUser;
      final childId = user?.linkedChildren.isNotEmpty == true
          ? user!.linkedChildren.first
          : '';
      final matches = MockParentRepository.instance.children.where(
        (child) => child.id == childId,
      );
      if (matches.isEmpty) return '3–4 years';
      final age = matches.first.age;
      if (age <= 2) return '2–3 years';
      if (age == 3) return '3–4 years';
      if (age == 4) return '4–5 years';
      return '5–6 years';
    }
    return '3–4 years';
  }

  void reset() {
    ageBand = '3–4 years';
    category = 'Creativity';
    location = 'Home';
    duration = '10–15 minutes';
    children = '1';
    preferences = '';
    materials
      ..clear()
      ..addAll(['Paper', 'Crayons']);
    ready = false;
    notifyListeners();
  }
}
