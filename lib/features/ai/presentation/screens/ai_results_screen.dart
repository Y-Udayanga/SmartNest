import 'package:flutter/material.dart';

import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../../domain/ai_feature_access.dart';
import '../navigation/ai_feature_pages.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_empty_state.dart';
import '../widgets/ai_recommendation_card.dart';
import '../widgets/suggestion_chip.dart';

class AIResultsScreen extends StatefulWidget {
  final bool initialSavedOnly;

  const AIResultsScreen({super.key, this.initialSavedOnly = false});

  @override
  State<AIResultsScreen> createState() => _AIResultsScreenState();
}

class _AIResultsScreenState extends State<AIResultsScreen> {
  final _search = TextEditingController();
  final _repository = AIResultRepository.instance;
  late String _filter;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialSavedOnly ? 'saved' : 'all';
    _repository.addListener(_refresh);
    MockAuthRepository.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    _repository.removeListener(_refresh);
    MockAuthRepository.instance.removeListener(_refresh);
    _search.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  List<AIResult> get _visible {
    final userId = MockAuthRepository.instance.currentUser?.id;
    final query = _search.text.trim().toLowerCase();
    return _repository
        .resultsFor(userId)
        .where((result) {
          if (_filter == 'saved' && !result.isSaved) return false;
          if (_filter != 'all' &&
              _filter != 'saved' &&
              result.type.name != _filter) {
            return false;
          }
          if (query.isEmpty) return true;
          final haystack =
              '${result.title} ${result.content} ${result.type.shortLabel}'
                  .toLowerCase();
          return haystack.contains(query);
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final role = MockAuthRepository.instance.currentUser?.role;
    final features = AIFeatureAccess.forRole(role);
    final visible = _visible;

    return AIAssistantScaffold(
      title: 'AI Results',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Search demo results',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in [
                  'all',
                  'saved',
                  ...features.map((feature) => feature.name),
                ])
                  SuggestionChip(
                    label: _label(item),
                    selected: _filter == item,
                    onTap: () => setState(() => _filter = item),
                  ),
              ],
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? const AIEmptyState(
                    title: 'Nothing in this view',
                    message: 'Generate a demo idea, or change the search and filters.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final result = visible[index];
                      return AIRecommendationCard(
                        result: result,
                        onOpen: () => openAIResultDetail(context, result.id),
                        onSaveToggle: () =>
                            _repository.setSaved(result.id, !result.isSaved),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _label(String filter) {
    switch (filter) {
      case 'all':
        return 'All';
      case 'saved':
        return 'Saved';
      default:
        for (final feature in AIFeatureType.values) {
          if (feature.name == filter) return feature.shortLabel;
        }
        return filter;
    }
  }
}

void openAIResultsPage(BuildContext context, {bool savedOnly = false}) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => AIResultsScreen(initialSavedOnly: savedOnly),
    ),
  );
}
