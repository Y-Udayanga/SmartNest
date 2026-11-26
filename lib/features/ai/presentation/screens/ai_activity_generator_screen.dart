import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/services/locale_service.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/lesson_plan_model.dart';
import '../../../auth/data/models/user_role.dart';
import '../../domain/ai_account_session.dart';
import '../../../parent/presentation/screens/parent_home_activity_suggestions_screen.dart';
import '../../../teacher/presentation/screens/teacher_lesson_plans_screen.dart';
import '../../data/models/ai_activity_request.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_generation_phase.dart';
import '../../data/models/ai_refine_request.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../controllers/ai_controller.dart';
import '../session/ai_activity_session.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_section_card.dart';
import '../widgets/ai_empty_state.dart';
import '../widgets/ai_error_state.dart';
import '../widgets/ai_loading_indicator.dart';
import '../widgets/ai_prompt_input.dart';
import '../widgets/suggestion_chip.dart';
import 'ai_result_detail_screen.dart';
import 'ai_results_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AIActivityGeneratorScreen extends StatefulWidget {
  final String? initialPrompt;
  final Map<String, String> initialParameters;
  final ValueChanged<AIRefineRequest>? onRefine;
  final AIController? assistant;

  const AIActivityGeneratorScreen({
    super.key,
    this.initialPrompt,
    this.initialParameters = const {},
    this.onRefine,
    this.assistant,
  });

  @override
  State<AIActivityGeneratorScreen> createState() =>
      _AIActivityGeneratorScreenState();
}

class _AIActivityGeneratorScreenState extends State<AIActivityGeneratorScreen> {
  final _preferences = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _formKey = GlobalKey();
  late final AIController _controller;
  final _session = AIActivitySession.instance;
  final _repository = AIResultRepository.instance;
  String? _previewId;
  String? _validation;

  bool get _allowed =>
      AiAccountSession.instance.allows(AIFeatureType.activityGeneration);

  bool get _teacher => AiAccountSession.instance.role == UserRole.teacher;

  @override
  void initState() {
    super.initState();
    _controller = widget.assistant ?? AIController.instance;
    _session.ensureReady();
    if (widget.initialParameters.isNotEmpty) {
      _session.applyStored(widget.initialParameters);
    }
    if (widget.initialPrompt != null &&
        widget.initialPrompt!.trim().isNotEmpty) {
      _session.setPreferences(widget.initialPrompt!.trim());
    }
    _preferences.text = _session.preferences;
    _controller.prepareForScreen();
    _controller.addListener(_refresh);
    _session.addListener(_refresh);
    _repository.addListener(_refresh);
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    _session.removeListener(_refresh);
    _repository.removeListener(_refresh);
    _preferences.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  AIActivityRequest _request({String refinement = ''}) {
    return AIActivityRequest(
      ageBand: _session.ageBand,
      category: _session.category,
      location: _session.location,
      duration: _session.duration,
      materials: _session.materials.toList(),
      children: _session.children,
      preferences: _preferences.text,
      audience: _teacher ? 'teacher' : 'parent',
      refinement: refinement,
    );
  }

  Future<void> _generate({String refinement = ''}) async {
    if (!_allowed || _controller.isBusy) return;
    if (_session.materials.isEmpty) {
      setState(
        () => _validation = 'Choose materials, or pick No Special Materials.',
      );
      return;
    }
    final made = _request(refinement: refinement);
    _session.setPreferences(_preferences.text);
    setState(() => _validation = null);
    final directive = LocaleService.instance.aiLanguagePromptDirective;
    final result = await _controller.submit(
      type: AIFeatureType.activityGeneration,
      prompt: directive.isNotEmpty ? '${made.prompt}$directive' : made.prompt,
      parameters: made.parameters,
    );
    if (!mounted || result == null) return;
    setState(() => _previewId = result.id);
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AIResultsScreen()));
  }

  Future<void> _retry() async {
    final result = await _controller.retry();
    if (!mounted || result == null) return;
    setState(() => _previewId = result.id);
  }

  void _changeParameters() {
    final target = _formKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _openDetails() async {
    final id = _previewId;
    if (id == null) return;
    final refine = await Navigator.of(context).push<AIRefineRequest>(
      MaterialPageRoute(builder: (_) => AIResultDetailScreen(resultId: id)),
    );
    if (!mounted || refine == null) return;
    if (refine.type == AIFeatureType.activityGeneration) {
      _session.applyStored(refine.parameters);
      _preferences.text = refine.prompt;
      _session.setPreferences(refine.prompt);
      _focus.requestFocus();
      return;
    }
    widget.onRefine?.call(refine);
  }

  void _useInPlanner(AIResult result) {
    final steps = _bullets(result, 'Steps').join('\n');
    final materials = _bullets(result, 'Materials').join(', ');
    final objective = _body(result, 'Learning objective') ?? result.content;
    final tips = _body(result, 'Adaptation suggestions') ?? '';
    final minutes = _plannerMinutes(
      _body(result, 'Duration') ?? _session.duration,
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TeacherLessonPlansScreen(
          showAppBarBackButton: true,
          draftPrefill: LessonPlanDraftPrefill(
            title: result.title,
            theme: _lessonCategory(_session.category),
            objective: objective,
            category: _lessonCategory(_session.category),
            materials: materials.isEmpty
                ? 'Large classroom materials'
                : materials,
            activities: steps.isEmpty ? result.content : steps,
            notes:
                '$tips ${result.attribution} Review and edit before saving. This draft is not published.',
            durationMinutes: minutes,
            classroomName: MockTeacherRepository.instance.currentClassroom.name,
          ),
        ),
      ),
    );
  }

  void _openHomeIdeas(AIResult result) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ParentHomeActivitySuggestionsScreen(
          showAppBarBackButton: true,
          demoIdeaTitle: result.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const AIAssistantScaffold(
        title: 'AI Activity Generator',
        body: AIEmptyState(
          title: 'Parent or teacher account needed',
          message:
              'Activity ideas follow the signed-in parent or teacher account.',
        ),
      );
    }

    final result = _previewId == null ? null : _repository.find(_previewId!);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final validationError =
        _validation ??
        (_controller.phase == AIGenerationPhase.error && !_controller.canRetry
            ? _controller.errorMessage
            : null);

    return AIAssistantScaffold(
      title: 'AI Activity Generator',
      actions: [
        IconButton(
          tooltip: 'AI Results'.tr(),
          onPressed: () => openAIResultsPage(context),
          icon: const Icon(Icons.auto_awesome_rounded),
        ),
      ],
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const _ActivityHeader(),
          const SizedBox(height: 16),
          Container(key: _formKey, child: _form(context, validationError)),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('ai-generate-button'),
            onPressed: _controller.isBusy ? null : () => _generate(),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.peachDark,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
            ),
            child: Text(
              _controller.isBusy ? 'Generating…' : 'Generate My Activity',
            ),
          ),
          const SizedBox(height: 16),
          if (_controller.isBusy)
            const AILoadingIndicator(label: 'Creating a demo activity…'),
          if (_controller.canRetry)
            AIErrorState(
              message: _controller.errorMessage ?? 'Please try again.',
              title: _controller.failureTitle,
              onRetry: _retry,
            ),
          if (result != null)
            _ActivityPreview(
              result: result,
              reduceMotion: reduce,
              teacher: _teacher,
              onOpenResults: () => openAIResultsPage(context),
              onAnother: () => _generate(refinement: 'another'),
              onChange: _changeParameters,
              onRefine: (key) => _generate(refinement: key),
              onSave: () => _repository.setSaved(result.id, !result.isSaved),
              onDetails: _openDetails,
              onPlanner: _teacher ? () => _useInPlanner(result) : null,
              onHomeIdeas: _teacher ? null : () => _openHomeIdeas(result),
            ),
        ],
      ),
    );
  }

  Widget _form(BuildContext context, String? validationError) {
    final wide =
        MediaQuery.sizeOf(context).width >=
        800 * (MediaQuery.textScalerOf(context).scale(14) / 14);
    final age = _choiceGroup(
      'Child age range',
      AIActivitySession.ageBands,
      _session.ageBand,
      _session.selectAge,
    );
    final duration = _choiceGroup(
      'Estimated duration',
      AIActivitySession.durations,
      _session.duration,
      _session.selectDuration,
    );
    return AISectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Activity idea'.tr(), style: AppTextStyles.cardTitle(fontSize: 18)),
          const SizedBox(height: 6),
          Text(
            _teacher
                ? 'Choices shape a classroom sample. They are not a record about a child.'
                : 'Choices shape a simple home sample. They are not a record about your child.',
            style: AppTextStyles.body(
              color: SmartNestPalette.active.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 14),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: age),
                const SizedBox(width: 16),
                Expanded(child: duration),
              ],
            )
          else ...[
            age,
            duration,
          ],
          Text(
            'Learning category'.tr(),
            style: AppTextStyles.bodyMedium(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in AIActivitySession.categories)
                SuggestionChip(
                  key: ValueKey('activity-category-$item'),
                  label: item,
                  icon: _categoryIcon(item),
                  selected: _session.category == item,
                  accent: AppColors.peachDark,
                  onTap: () => _session.selectCategory(item),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _choiceGroup(
            'Activity location',
            AIActivitySession.locations,
            _session.location,
            _session.selectLocation,
          ),
          _choiceGroup(
            'Number of children',
            AIActivitySession.groupSizes,
            _session.children,
            _session.selectChildren,
          ),
          Text(
            'Materials available',
            style: AppTextStyles.bodyMedium(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in AIActivitySession.materialChoices)
                SuggestionChip(
                  key: ValueKey('activity-material-$item'),
                  label: item,
                  selected: _session.materials.contains(item),
                  accent: AppColors.peachDark,
                  onTap: () => _session.toggleMaterial(item),
                ),
            ],
          ),
          const SizedBox(height: 14),
          AIPromptInput(
            controller: _preferences,
            focusNode: _focus,
            label: 'Special preferences (optional)',
            hint: 'A color, a favorite song, or leave this blank',
            errorText: validationError,
            onChanged: (value) {
              _session.setPreferences(value);
              _controller.clearValidationError();
              if (_validation != null) setState(() => _validation = null);
            },
          ),
        ],
      ),
    );
  }

  Widget _choiceGroup(
    String label,
    List<String> choices,
    String selected,
    ValueChanged<String> onSelected,
  ) {
    final prefix = label.toLowerCase().contains('age')
        ? 'activity-age'
        : label.toLowerCase().contains('duration')
        ? 'activity-duration'
        : label.toLowerCase().contains('location')
        ? 'activity-location'
        : 'activity-children';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.bodyMedium(fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final choice in choices)
                SuggestionChip(
                  key: ValueKey('$prefix-$choice'),
                  label: choice,
                  selected: selected == choice,
                  accent: AppColors.peachDark,
                  onTap: () => onSelected(choice),
                ),
            ],
          ),
        ],
      ),
    );
  }

  List<String> _bullets(AIResult result, String heading) {
    for (final section in result.sections) {
      if (section.heading == heading) return section.bullets;
    }
    return const [];
  }

  String? _body(AIResult result, String heading) {
    for (final section in result.sections) {
      if (section.heading == heading && section.body.isNotEmpty) {
        return section.body;
      }
    }
    return null;
  }
}

class _ActivityHeader extends StatelessWidget {
  const _ActivityHeader();

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final art = _ActivityArt(animate: !reduce);
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AiBadge(label: 'Demonstration'),
        const SizedBox(height: 10),
        Text(
          'AI Activity Generator'.tr(),
          style: AppTextStyles.screenTitle(fontSize: 24),
        ),
        const SizedBox(height: 6),
        Text(
          'Turn little ideas into big adventures!',
          style: AppTextStyles.body(color: context.palette.textSecondary),
        ),
      ],
    );
    return AISectionCard(
      accent: context.palette.peach,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth <
              480 * (MediaQuery.textScalerOf(context).scale(14) / 14)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [art, const SizedBox(height: 16), copy],
            );
          }
          return Row(
            children: [
              art,
              const SizedBox(width: 20),
              Expanded(child: copy),
            ],
          );
        },
      ),
    );
  }
}

class _ActivityArt extends StatefulWidget {
  final bool animate;

  const _ActivityArt({required this.animate});

  @override
  State<_ActivityArt> createState() => _ActivityArtState();
}

class _ActivityArtState extends State<_ActivityArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (widget.animate) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _ActivityArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.animate) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final lift = widget.animate ? (_controller.value * 4) : 0.0;
        return Transform.translate(offset: Offset(0, -lift), child: child);
      },
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: SmartNestPalette.active.card,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Icon(
          Icons.palette_rounded,
          color: context.palette.peach,
          size: 36,
        ),
      ),
    );
  }
}

class _ActivityPreview extends StatelessWidget {
  final AIResult result;
  final bool reduceMotion;
  final bool teacher;
  final VoidCallback onOpenResults;
  final VoidCallback onAnother;
  final VoidCallback onChange;
  final ValueChanged<String> onRefine;
  final VoidCallback onSave;
  final VoidCallback onDetails;
  final VoidCallback? onPlanner;
  final VoidCallback? onHomeIdeas;

  const _ActivityPreview({
    required this.result,
    required this.reduceMotion,
    required this.teacher,
    required this.onOpenResults,
    required this.onAnother,
    required this.onChange,
    required this.onRefine,
    required this.onSave,
    required this.onDetails,
    required this.onPlanner,
    required this.onHomeIdeas,
  });

  @override
  Widget build(BuildContext context) {
    final duration =
        _section('Duration') ?? result.parameters['duration'] ?? '';
    final category =
        _section('Category') ?? result.parameters['category'] ?? '';
    final card = Container(
      key: const Key('activity-preview'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SmartNestPalette.active.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.accentPeach),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AiBadge(label: 'Demo'),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: context.palette.peach),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.title,
                  style: AppTextStyles.cardTitle(fontSize: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (duration.isNotEmpty) _pill(duration),
              if (category.isNotEmpty) _pill(category),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('activity-open-results'),
            onPressed: onOpenResults,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.peachDark,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            child: const Text('Open AI Results'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _outline(
                'Generate another idea',
                const Key('activity-again'),
                onAnother,
              ),
              _outline(
                'Change parameters',
                const Key('activity-change'),
                onChange,
              ),
              _outline(
                'Make it simpler',
                Key('activity-refine-simpler-${result.id}'),
                () => onRefine('simpler'),
              ),
              _outline(
                result.isSaved ? 'Remove saved activity' : 'Save activity',
                Key('activity-save-${result.id}'),
                onSave,
              ),
              _outline(
                'Open details',
                Key('activity-details-${result.id}'),
                onDetails,
              ),
              if (teacher && onPlanner != null)
                _outline(
                  'Use in Lesson Planner',
                  Key('activity-planner-${result.id}'),
                  onPlanner!,
                ),
              if (!teacher && onHomeIdeas != null)
                _outline(
                  'Home activity ideas',
                  Key('activity-home-${result.id}'),
                  onHomeIdeas!,
                ),
            ],
          ),
          if (result.isSaved) ...[
            const SizedBox(height: 8),
            Text(
              'Saved in this session.',
              style: AppTextStyles.caption(color: AppColors.mintGreenDark),
            ),
          ],
        ],
      ),
    );
    if (reduceMotion) return card;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 12),
          child: child,
        ),
      ),
      child: card,
    );
  }

  String? _section(String heading) {
    for (final section in result.sections) {
      if (section.heading == heading && section.body.isNotEmpty) {
        return section.body;
      }
    }
    return null;
  }

  Widget _pill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: SmartNestPalette.active.peachTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption(fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _outline(String label, Key key, VoidCallback onPressed) {
    return OutlinedButton(
      key: key,
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)),
      child: Text(label),
    );
  }
}

IconData _categoryIcon(String category) {
  return switch (category) {
    'Language' => Icons.menu_book_rounded,
    'Early Mathematics' => Icons.calculate_rounded,
    'Motor Skills' => Icons.directions_run_rounded,
    'Nature' => Icons.park_rounded,
    'Music' => Icons.music_note_rounded,
    'Social Skills' => Icons.groups_rounded,
    'Sensory Exploration' => Icons.back_hand_rounded,
    _ => Icons.palette_rounded,
  };
}

String _lessonCategory(String category) {
  return switch (category) {
    'Creativity' => 'Arts & Crafts',
    'Early Mathematics' => 'Early Mathematics',
    'Motor Skills' => 'Physical Development',
    'Social Skills' => 'Social Learning',
    'Sensory Exploration' => 'Sensory Play',
    'Language' => 'Language',
    'Music' => 'Music',
    'Nature' => 'Nature',
    _ => 'Arts & Crafts',
  };
}

int _plannerMinutes(String label) {
  final matches = RegExp(r'\d+')
      .allMatches(label)
      .map((match) => int.parse(match.group(0)!))
      .toList();
  if (matches.isEmpty) return 15;
  return matches.last;
}
