import '../data/models/ai_feature_type.dart';
import '../data/models/ai_result.dart';

/// Filters and sorts demo results without reading the assistant service.
class AIResultQuery {
  static List<AIResult> apply({
    required List<AIResult> results,
    required String filter,
    required String sort,
    required String search,
  }) {
    final query = search.trim().toLowerCase();
    final matched = results.where((result) {
      if (filter == 'saved' && !result.isSaved) return false;
      if (filter != 'all' && filter != 'saved' && result.type.name != filter) {
        return false;
      }
      if (query.isEmpty) return true;
      return _haystack(result).contains(query);
    }).toList();

    matched.sort((a, b) {
      if (sort == 'oldest') return a.createdAt.compareTo(b.createdAt);
      if (sort == 'saved') {
        final aSaved = a.savedAt;
        final bSaved = b.savedAt;
        if (aSaved == null && bSaved == null) {
          return b.createdAt.compareTo(a.createdAt);
        }
        if (aSaved == null) {
          return 1;
        }
        if (bSaved == null) {
          return -1;
        }
        return bSaved.compareTo(aSaved);
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return matched;
  }

  static String _haystack(AIResult result) {
    final parameterText = result.parameters.entries
        .map((entry) => '${entry.key} ${entry.value}')
        .join(' ');
    final sectionText = result.sections
        .map(
          (section) =>
              '${section.heading} ${section.body} ${section.bullets.join(' ')}',
        )
        .join(' ');
    return '${result.title} ${result.content} ${result.type.title} ${result.type.shortLabel} $parameterText $sectionText'
        .toLowerCase();
  }
}
