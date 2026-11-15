import 'package:flutter/foundation.dart';

import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/classroom_model.dart';
import '../../data/models/ai_ids.dart';

class AICopilotMessage {
  final String id;
  final bool fromUser;
  final String text;
  final DateTime sentAt;
  final String? resultId;

  const AICopilotMessage({
    required this.id,
    required this.fromUser,
    required this.text,
    required this.sentAt,
    this.resultId,
  });
}

/// In-session teacher copilot conversation and teaching context.
class AICopilotSession extends ChangeNotifier {
  AICopilotSession._();

  static final AICopilotSession instance = AICopilotSession._();

  static const List<String> ageBands = ['2–3 years', '3–4 years', '4–5 years'];
  static const List<String> durations = [
    '10 minutes',
    '15 minutes',
    '20 minutes',
    '30 minutes',
  ];
  static const List<String> categories = [
    'Early Mathematics',
    'Language',
    'Arts & Crafts',
    'Social Learning',
    'Music',
    'Nature',
  ];
  static const List<String> materialChoices = [
    'Blocks',
    'Number cards',
    'Scarves',
    'Picture cards',
    'Paper',
    'Shakers',
  ];

  final List<AICopilotMessage> messages = [];
  String classroomId = '';
  String ageBand = '3–4 years';
  String category = 'Early Mathematics';
  String duration = '15 minutes';
  final Set<String> materials = {'Blocks', 'Number cards'};

  ClassroomModel get classroom {
    final rooms = MockTeacherRepository.instance.classrooms;
    return rooms.firstWhere(
      (room) => room.id == classroomId,
      orElse: () => rooms.first,
    );
  }

  void ensureReady({bool seedGreeting = true}) {
    var changed = false;
    if (classroomId.isEmpty) {
      final room = MockTeacherRepository.instance.currentClassroom;
      classroomId = room.id;
      ageBand = ageBandFor(room);
      changed = true;
    }
    if (messages.isEmpty && seedGreeting) {
      messages.add(
        AICopilotMessage(
          id: AIIds.next('ai_msg'),
          fromUser: false,
          text: 'Hi! I can draft circle-time ideas from SmartNest sample content. Tell me what you would like to plan, then review it before you teach.',
          sentAt: DateTime.now(),
        ),
      );
      changed = true;
    }
    if (changed) notifyListeners();
  }

  void addMessage({
    required bool fromUser,
    required String text,
    String? resultId,
  }) {
    messages.add(
      AICopilotMessage(
        id: AIIds.next('ai_msg'),
        fromUser: fromUser,
        text: text,
        sentAt: DateTime.now(),
        resultId: resultId,
      ),
    );
    notifyListeners();
  }

  void selectClassroom(ClassroomModel room) {
    classroomId = room.id;
    ageBand = ageBandFor(room);
    MockTeacherRepository.instance.selectClassroom(room.id);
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

  void selectDuration(String value) {
    duration = value;
    notifyListeners();
  }

  void toggleMaterial(String value) {
    if (materials.contains(value)) {
      materials.remove(value);
    } else {
      materials.add(value);
    }
    notifyListeners();
  }

  void applyStored(Map<String, String> parameters) {
    final age = parameters['ageBand'];
    if (age != null && ageBands.contains(age)) ageBand = age;
    final nextCategory = parameters['category'];
    if (nextCategory != null && categories.contains(nextCategory)) {
      category = nextCategory;
    }
    final nextDuration = parameters['duration'];
    if (nextDuration != null && durations.contains(nextDuration)) {
      duration = nextDuration;
    }
    final storedMaterials = parameters['materials'];
    if (storedMaterials != null &&
        storedMaterials.isNotEmpty &&
        storedMaterials != 'No extra materials') {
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
    final roomName = parameters['classroom'];
    if (roomName != null && roomName.isNotEmpty) {
      final rooms = MockTeacherRepository.instance.classrooms.where(
        (room) => room.name == roomName,
      );
      if (rooms.isNotEmpty) classroomId = rooms.first.id;
    }
    notifyListeners();
  }

  void applyRefinement(String refinement) {
    switch (refinement) {
      case 'simpler':
        duration = '10 minutes';
      case 'fewer':
        materials
          ..clear()
          ..add('Blocks');
      case 'younger':
        ageBand = '2–3 years';
        duration = '10 minutes';
        materials
          ..clear()
          ..add('Blocks');
      default:
        break;
    }
    notifyListeners();
  }

  Map<String, String> parameters({String refinement = ''}) {
    return {
      'classroom': classroom.name,
      'ageBand': ageBand,
      'category': category,
      'materials': materials.isEmpty
          ? 'No extra materials'
          : (materials.toList()..sort()).join(', '),
      'duration': duration,
      'group': 'Circle time',
      if (refinement.isNotEmpty) 'refinement': refinement,
    };
  }

  static String ageBandFor(ClassroomModel room) {
    final label = room.ageGroup.toLowerCase();
    if (label.contains('2')) return '2–3 years';
    if (label.contains('4 - 5') || label.contains('4-5')) return '4–5 years';
    return '3–4 years';
  }

  void reset() {
    messages.clear();
    classroomId = '';
    ageBand = '3–4 years';
    category = 'Early Mathematics';
    duration = '15 minutes';
    materials
      ..clear()
      ..addAll(['Blocks', 'Number cards']);
    notifyListeners();
  }
}
