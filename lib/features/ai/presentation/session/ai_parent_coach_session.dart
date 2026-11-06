import 'package:flutter/foundation.dart';

import '../../data/models/ai_result.dart';

class ParentCoachMessage {
  final String id;
  String text;
  final bool fromParent;
  final DateTime sentAt;
  String? resultId;
  String? question;
  bool pending;

  ParentCoachMessage({
    required this.id,
    required this.text,
    required this.fromParent,
    required this.sentAt,
    this.resultId,
    this.question,
    this.pending = false,
  });
}

/// In-memory chat for the parent coach demo.
class AIParentCoachSession extends ChangeNotifier {
  AIParentCoachSession._();

  static final AIParentCoachSession instance = AIParentCoachSession._();

  static const welcomeText =
      "Hello! I'm your SmartNest Parent Coach. I can share fun learning activities, daily routine ideas, and general tips for supporting your child's nursery experience.";

  bool ready = false;
  String? childId;
  String ageBand = '4–5 years';
  String interest = '';
  String topic = 'Learning at Home';
  String lastQuestion = '';
  final List<ParentCoachMessage> messages = [];
  int _sequence = 0;

  void ensureReady({
    required String childId,
    required String ageBand,
    required String interest,
  }) {
    if (ready) return;
    ready = true;
    this.childId = childId;
    this.ageBand = ageBand;
    this.interest = interest;
    messages.add(
      ParentCoachMessage(
        id: 'coach_welcome',
        text: welcomeText,
        fromParent: false,
        sentAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void selectChild({
    required String id,
    required String ageBand,
    required String interest,
  }) {
    childId = id;
    this.ageBand = ageBand;
    if (interest.isNotEmpty) this.interest = interest;
    notifyListeners();
  }

  void selectAge(String value) {
    ageBand = value;
    notifyListeners();
  }

  void selectInterest(String value) {
    interest = value;
    notifyListeners();
  }

  void selectTopic(String value) {
    topic = value;
    notifyListeners();
  }

  void applyStored(Map<String, String> parameters) {
    final nextTopic = parameters['topic'];
    if (nextTopic != null && nextTopic.isNotEmpty) topic = nextTopic;
    final age = parameters['ageBand'];
    if (age != null && age.isNotEmpty) ageBand = age;
    final nextInterest = parameters['interest'];
    if (nextInterest != null && nextInterest.isNotEmpty) {
      interest = nextInterest;
    }
    notifyListeners();
  }

  void addParentMessage(String text) {
    messages.add(
      ParentCoachMessage(
        id: 'coach_msg_${_sequence++}',
        text: text,
        fromParent: true,
        sentAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void addPending(String question) {
    messages.add(
      ParentCoachMessage(
        id: 'coach_msg_${_sequence++}',
        text: 'Thinking of a gentle idea…',
        fromParent: false,
        sentAt: DateTime.now(),
        question: question,
        pending: true,
      ),
    );
    notifyListeners();
  }

  void completePending(AIResult result) {
    final pending = messages.lastWhere(
      (message) => message.pending,
      orElse: () => messages.last,
    );
    pending.pending = false;
    pending.resultId = result.id;
    pending.text = 'Here is a gentle idea: ${result.title}';
    notifyListeners();
  }

  void failPending(String message) {
    final pending = messages.lastWhere(
      (item) => item.pending,
      orElse: () => messages.last,
    );
    pending.pending = false;
    pending.text = message;
    notifyListeners();
  }

  void reset() {
    ready = false;
    childId = null;
    ageBand = '4–5 years';
    interest = '';
    topic = 'Learning at Home';
    lastQuestion = '';
    messages.clear();
    _sequence = 0;
    notifyListeners();
  }
}
