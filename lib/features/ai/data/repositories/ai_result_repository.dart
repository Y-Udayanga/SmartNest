import 'package:flutter/foundation.dart';

import '../../../../core/config/dashboard_data_policy.dart';

import '../models/ai_request.dart';
import '../models/ai_result.dart';

/// In-memory store for demo requests and results.
///
/// Results last for this app session only. Nothing is written to a backend.
class AIResultRepository extends ChangeNotifier {
  AIResultRepository._();

  static final AIResultRepository instance = AIResultRepository._();

  final List<AIRequest> _requests = [];
  final List<AIResult> _results = [];

  List<AIRequest> get requests => List<AIRequest>.unmodifiable(_requests);

  List<AIResult> get results {
    final copy = List<AIResult>.from(_results);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<AIResult>.unmodifiable(copy);
  }

  List<AIResult> resultsFor(String? userId) {
    if (userId == null || userId.isEmpty) return const [];
    return results
        .where(
          (result) =>
              result.ownerUserId == userId &&
              (DashboardDataPolicy.useFixtures || result.fromCallable),
        )
        .toList(growable: false);
  }

  List<AIResult> savedFor(String? userId) {
    return resultsFor(userId)
        .where((result) => result.isSaved)
        .toList(growable: false);
  }

  AIResult? find(String id) {
    for (final result in _results) {
      if (result.id == id) return result;
    }
    return null;
  }

  AIRequest? findRequest(String id) {
    for (final request in _requests) {
      if (request.id == id) return request;
    }
    return null;
  }

  void recordRequest(AIRequest request) {
    _requests.add(request);
    notifyListeners();
  }

  void addResult(AIResult result) {
    _results.add(result);
    notifyListeners();
  }

  void update(AIResult result) {
    final index = _results.indexWhere((item) => item.id == result.id);
    if (index == -1) return;
    _results[index] = result;
    notifyListeners();
  }

  void setSaved(String id, bool saved) {
    final current = find(id);
    if (current == null || current.isSaved == saved) return;
    update(
      current.copyWith(
        isSaved: saved,
        savedAt: saved ? DateTime.now() : null,
        clearSavedAt: !saved,
      ),
    );
  }

  void setFavorite(String id, bool favorite) {
    final current = find(id);
    if (current == null || current.isFavorite == favorite) return;
    update(current.copyWith(isFavorite: favorite));
  }

  void setReviewed(String id, bool reviewed) {
    final current = find(id);
    if (current == null || current.isReviewed == reviewed) return;
    update(current.copyWith(isReviewed: reviewed));
  }

  void linkRefinement(String id, String sourceResultId) {
    final current = find(id);
    if (current == null || sourceResultId.isEmpty) return;
    update(current.copyWith(refinedFromId: sourceResultId));
  }

  void setFeedback(String id, AIFeedbackChoice feedback) {
    final current = find(id);
    if (current == null) return;
    update(current.copyWith(feedback: feedback));
  }

  void setContent(String id, String content) {
    final current = find(id);
    if (current == null || current.content == content) return;
    update(current.copyWith(content: content));
  }

  void resetSession() {
    _requests.clear();
    _results.clear();
    notifyListeners();
  }
}
