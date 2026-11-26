import '../../../../core/theme/smart_nest_palette.dart';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../../domain/ai_account_session.dart';
import '../../domain/ai_feature_access.dart';
import '../../domain/ai_result_ideas.dart';
import '../../domain/ai_result_query.dart';
import '../navigation/ai_feature_pages.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_section_card.dart';
import '../widgets/ai_empty_state.dart';
import '../widgets/ai_recommendation_card.dart';
import '../widgets/smartnest_ai_mascot.dart';
import '../widgets/suggestion_chip.dart';

import '../../../../core/localization/app_strings.dart';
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
  String _sort = 'newest';

  @override
  void initState() {
    super.initState();
    _filter = widget.initialSavedOnly ? 'saved' : 'all';
    _repository.addListener(_refresh);
    AiAccountSession.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    _repository.removeListener(_refresh);
    AiAccountSession.instance.removeListener(_refresh);
    _search.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  List<AIResult> _owned() {
    return _repository.resultsFor(AiAccountSession.instance.userId);
  }

  List<AIResult> _query(String filter) {
    return AIResultQuery.apply(
      results: _owned(),
      filter: filter,
      sort: _sort,
      search: _search.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = AiAccountSession.instance.role;
    final features = AIFeatureAccess.forRole(role);
    final owned = _owned();
    final visible = _query(_filter);
    final searching = _search.text.trim().isNotEmpty;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final showSavedSection = _filter == 'all' || _filter == 'saved';
    final saved = showSavedSection ? _query('saved') : const <AIResult>[];
    final listed = _filter == 'all'
        ? visible.where((result) => !result.isSaved).toList(growable: false)
        : visible;

    return AIAssistantScaffold(
      title: 'AI Results & Recommendations',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _header(),
          const SizedBox(height: 16),
          AISectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('results-search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Search results',
                    hintText: 'Title, idea, or feature',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in _filters(features))
                      AnimatedContainer(
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        child: SuggestionChip(
                          key: Key('results-filter-${item.$1}'),
                          label: item.$2,
                          selected: _filter == item.$1,
                          onTap: () => setState(() => _filter = item.$1),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in const [
                      ('newest', 'Newest'),
                      ('oldest', 'Oldest'),
                      ('saved', 'Recently Saved'),
                    ])
                      SuggestionChip(
                        key: Key('results-sort-${item.$1}'),
                        label: item.$2,
                        selected: _sort == item.$1,
                        onTap: () => setState(() => _sort = item.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (owned.isEmpty && !searching)
            const AIEmptyState(
              title: 'No generated results yet',
              message: 'Create an idea from Home, then come back to organize it here.',
              icon: Icons.auto_awesome_outlined,
            )
          else if (visible.isEmpty && searching)
            AIEmptyState(
              title: 'No matches for that search',
              message: 'Try a title, a feature name, or a word from the idea.',
              icon: Icons.search_off_rounded,
              actionLabel: 'Clear search',
              onAction: () {
                _search.clear();
                setState(() {});
              },
            )
          else ...[
            if (showSavedSection) ...[
              Text(
                'Saved results',
                style: AppTextStyles.cardTitle(fontSize: 18),
              ),
              const SizedBox(height: 8),
              if (saved.isEmpty)
                const AIEmptyState(
                  compact: true,
                  title: 'No saved results yet',
                  message:
                      'Save an idea and it stays here until this visit ends.',
                  icon: Icons.bookmark_border_rounded,
                )
              else
                for (final result in saved) _card(result),
            ],
            if (_filter != 'saved') ...[
              Text(
                _filter == 'all' ? 'All results' : _filterLabel(_filter),
                style: AppTextStyles.cardTitle(fontSize: 18),
              ),
              const SizedBox(height: 8),
              if (listed.isEmpty && saved.isNotEmpty)
                Text(
                  'Saved ideas are listed above.',
                  style: AppTextStyles.caption(),
                )
              else if (listed.isEmpty)
                const AIEmptyState(
                  compact: true,
                  title: 'Nothing in this view',
                  message:
                      'Choose another filter or create a new response idea.',
                )
              else
                for (final result in listed) _card(result),
            ],
          ],
          if (features.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'More Ideas for You',
              style: AppTextStyles.cardTitle(fontSize: 18),
            ),
            const SizedBox(height: 4),
            Text(
              'Related prompt ideas based on this result type.',
              style: AppTextStyles.caption(),
            ),
            const SizedBox(height: 8),
            for (final idea in AIResultIdeas.forType(
              _ideaType(visible, features),
            ))
              _ideaCard(idea),
          ],
        ],
      ),
    );
  }

  Widget _header() {
    return AISectionCard(
      accent: context.palette.sky,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SmartNestAIMascot(size: 72),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Results & Recommendations'.tr(),
                  style: AppTextStyles.screenTitle(fontSize: 24),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your creative ideas, all in one place!',
                  style: AppTextStyles.body(fontSize: 15),
                ),
                const SizedBox(height: 8),
                const AiBadge(label: 'Demonstration'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(AIResult result) {
    return AIRecommendationCard(
      result: result,
      onOpen: () => openAIResultDetail(context, result.id),
      onSaveToggle: () {
        final next = !result.isSaved;
        _repository.setSaved(result.id, next);
        showAISnackBar(
          context,
          next
              ? 'Saved for this response session.'
              : 'Removed from saved ideas. The original request is unchanged.',
        );
      },
      onFavorite: () => _repository.setFavorite(result.id, !result.isFavorite),
    );
  }

  Widget _ideaCard(AIResultIdea idea) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: context.palette.surfaceFor(idea.type.tint),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: Key('results-idea-${idea.type.name}-${idea.title}'),
          borderRadius: BorderRadius.circular(16),
          onTap: () =>
              openAIFeaturePage(context, idea.type, initialPrompt: idea.prompt),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  idea.type.icon,
                  color: context.palette.accentFor(idea.type.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        idea.title,
                        style: AppTextStyles.cardTitle(fontSize: 15),
                      ),
                      Text(
                        idea.type.shortLabel,
                        style: AppTextStyles.caption(),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.palette.accentFor(idea.type.accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  AIFeatureType _ideaType(
    List<AIResult> visible,
    List<AIFeatureType> features,
  ) {
    if (visible.isNotEmpty) return visible.first.type;
    return features.first;
  }

  List<(String, String)> _filters(List<AIFeatureType> features) {
    final items = <(String, String)>[('all', 'All'), ('saved', 'Saved')];
    for (final feature in features) {
      items.add((feature.name, _filterLabel(feature.name)));
    }
    return items;
  }

  String _filterLabel(String filter) {
    switch (filter) {
      case 'all':
        return 'All';
      case 'saved':
        return 'Saved';
      case 'teacherCopilot':
        return 'Teacher Copilot';
      case 'activityGeneration':
        return 'Activities';
      case 'storyGeneration':
        return 'Stories';
      case 'parentCoaching':
        return 'Parent Guidance';
      default:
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
