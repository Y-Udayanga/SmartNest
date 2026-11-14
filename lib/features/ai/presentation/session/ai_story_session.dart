import 'package:flutter/foundation.dart';

import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../domain/ai_account_session.dart';
import '../../domain/ai_audience_context.dart';

/// In-session story form. Nothing here is saved to a child profile.
class AIStorySession extends ChangeNotifier {
  AIStorySession._();

  static final AIStorySession instance = AIStorySession._();

  static const List<String> themes = [
    'Friendship',
    'Kindness',
    'Sharing',
    'Nature',
    'Animals',
    'Adventure',
    'Imagination',
    'Teamwork',
    'Bedtime',
  ];
  static const List<String> characters = [
    'Bunny',
    'Teddy Bear',
    'Little Elephant',
    'Friendly Robot',
    'Butterfly',
    'Little Explorer',
    'Custom Character',
  ];
  static const List<String> settings = [
    'Magical Forest',
    'Nursery Classroom',
    'Animal Village',
    'Garden',
    'Seaside',
    'Dreamland',
  ];
  static const List<String> lengths = [
    'Short: 2–3 minutes',
    'Medium: 4–5 minutes',
    'Long: 6–8 minutes',
  ];
  static const List<String> ageBands = [
    '2–3 years',
    '3–4 years',
    '4–5 years',
    '5–6 years',
  ];
  static const List<String> learningThemes = [
    'Sharing',
    'Kind words',
    'Curiosity',
    'Helping friends',
    'Calm feelings',
    'Trying again',
  ];

  String theme = 'Friendship';
  String character = 'Bunny';
  String customCharacter = '';
  String ageBand = '4–5 years';
  String length = 'Medium: 4–5 minutes';
  String learning = 'Sharing';
  String setting = 'Garden';
  String idea = '';
  bool ready = false;

  void ensureReady() {
    if (ready) return;
    final role = AIAudienceContext.role;
    ageBand = _ageForRole(role);
    theme = 'Friendship';
    character = 'Bunny';
    customCharacter = '';
    length = 'Medium: 4–5 minutes';
    learning = 'Sharing';
    setting = 'Garden';
    ready = true;
    notifyListeners();
  }

  void selectTheme(String value) {
    theme = value;
    notifyListeners();
  }

  void selectCharacter(String value) {
    character = value;
    notifyListeners();
  }

  void setCustomCharacter(String value) {
    customCharacter = value;
    notifyListeners();
  }

  void selectAge(String value) {
    ageBand = value;
    notifyListeners();
  }

  void selectLength(String value) {
    length = value;
    notifyListeners();
  }

  void selectLearning(String value) {
    learning = value;
    notifyListeners();
  }

  void selectSetting(String value) {
    setting = value;
    notifyListeners();
  }

  void setIdea(String value) {
    idea = value;
    notifyListeners();
  }

  void applyStored(Map<String, String> parameters) {
    final nextTheme = parameters['theme'];
    if (nextTheme != null && themes.contains(nextTheme)) theme = nextTheme;
    final nextCharacter = parameters['character'];
    if (nextCharacter != null && characters.contains(nextCharacter)) {
      character = nextCharacter;
    }
    final nextAge = parameters['ageBand'];
    if (nextAge != null && ageBands.contains(nextAge)) ageBand = nextAge;
    final nextLength = parameters['length'];
    if (nextLength != null && lengths.contains(nextLength)) length = nextLength;
    final nextLearning = parameters['learning'];
    if (nextLearning != null && learningThemes.contains(nextLearning)) {
      learning = nextLearning;
    }
    final nextSetting = parameters['storySetting'];
    if (nextSetting != null && settings.contains(nextSetting)) {
      setting = nextSetting;
    }
    final custom = parameters['customCharacter'];
    if (custom != null && custom.trim().isNotEmpty) {
      customCharacter = custom.trim();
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
      if (!AiAccountSession.instance.isDemonstration) return '4–5 years';
      final user = MockAuthRepository.instance.currentUser;
      final childId = user?.linkedChildren.isNotEmpty == true
          ? user!.linkedChildren.first
          : '';
      final matches = MockParentRepository.instance.children.where(
        (child) => child.id == childId,
      );
      if (matches.isEmpty) return '4–5 years';
      final age = matches.first.age;
      if (age <= 2) return '2–3 years';
      if (age == 3) return '3–4 years';
      if (age == 4) return '4–5 years';
      return '5–6 years';
    }
    return '4–5 years';
  }

  void reset() {
    theme = 'Friendship';
    character = 'Bunny';
    customCharacter = '';
    ageBand = '4–5 years';
    length = 'Medium: 4–5 minutes';
    learning = 'Sharing';
    setting = 'Garden';
    idea = '';
    ready = false;
    notifyListeners();
  }
}
