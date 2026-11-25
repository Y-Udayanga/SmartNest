import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/services/locale_service.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/lesson_plan_model.dart';
import '../../../auth/data/models/user_role.dart';
import '../../domain/ai_account_session.dart';
import '../../../teacher/presentation/screens/teacher_lesson_plans_screen.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_generation_phase.dart';
import '../../data/models/ai_refine_request.dart';
import '../../data/models/ai_result.dart';
import '../../data/models/ai_story_request.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../controllers/ai_controller.dart';
import '../session/ai_story_session.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_section_card.dart';
import '../widgets/ai_empty_state.dart';
import '../widgets/ai_error_state.dart';
import '../widgets/ai_loading_indicator.dart';
import '../widgets/ai_prompt_input.dart';
import '../widgets/ai_story_reader.dart';
import '../widgets/smartnest_ai_mascot.dart';
import '../widgets/suggestion_chip.dart';
import 'ai_results_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AIStoryGeneratorScreen extends StatefulWidget {
  final String? initialPrompt;
  final Map<String, String> initialParameters;
  final ValueChanged<AIRefineRequest>? onRefine;
  final AIController? assistant;

  const AIStoryGeneratorScreen({
    super.key,
    this.initialPrompt,
    this.initialParameters = const {},
    this.onRefine,
    this.assistant,
  });

  @override
  State<AIStoryGeneratorScreen> createState() => _AIStoryGeneratorScreenState();
}

class _AIStoryGeneratorScreenState extends State<AIStoryGeneratorScreen> {
  final _idea = TextEditingController();
  final _customName = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _formKey = GlobalKey();
  late final AIController _controller;
  final _session = AIStorySession.instance;
  final _repository = AIResultRepository.instance;
  String? _readerId;
  String? _validation;

  bool get _allowed =>
      AiAccountSession.instance.allows(AIFeatureType.storyGeneration);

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
      _session.setIdea(widget.initialPrompt!.trim());
    }
    _idea.text = _session.idea;
    _customName.text = _session.customCharacter;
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
    _idea.dispose();
    _customName.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  AIStoryRequest _request({String refinement = ''}) {
    return AIStoryRequest(
      theme: _session.theme,
      character: _session.character,
      customCharacter: _customName.text,
      ageBand: _session.ageBand,
      length: _session.length,
      learning: _session.learning,
      setting: _session.setting,
      idea: _idea.text,
      audience: _teacher ? 'teacher' : 'parent',
      refinement: refinement,
    );
  }

  Future<void> _create({String refinement = ''}) async {
    if (!_allowed || _controller.isBusy) return;
    final idea = _idea.text.trim();
    final ideaLetters = idea.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (idea.isNotEmpty && ideaLetters.length < 3) {
      setState(
        () => _validation =
            'Add a few more words to the custom idea, or leave it blank.',
      );
      return;
    }
    if (_session.character == 'Custom Character' &&
        _customName.text.trim().length < 2) {
      setState(() => _validation = 'Add a name for the custom character.');
      return;
    }
    final made = _request(refinement: refinement);
    _session.setIdea(_idea.text);
    _session.setCustomCharacter(_customName.text);
    setState(() => _validation = null);
    final directive = LocaleService.instance.aiLanguagePromptDirective;
    final result = await _controller.submit(
      type: AIFeatureType.storyGeneration,
      prompt: directive.isNotEmpty ? '${made.prompt}$directive' : made.prompt,
      parameters: made.parameters,
    );
    if (!mounted || result == null) return;
    setState(() => _readerId = result.id);
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AIResultsScreen()));
  }

  Future<void> _retry() async {
    final result = await _controller.retry();
    if (!mounted || result == null) return;
    setState(() => _readerId = result.id);
  }

  void _returnToForm() {
    final target = _formKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _useInPlanner(AIResult result) {
    final story = _body(result, 'Story') ?? result.content;
    final moral = _body(result, 'Moral') ?? 'A kind story for the group.';
    final minutes = _plannerMinutes(_body(result, 'Reading time') ?? '5');
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TeacherLessonPlansScreen(
          showAppBarBackButton: true,
          draftPrefill: LessonPlanDraftPrefill(
            title: result.title,
            theme: 'Language',
            objective: moral,
            category: 'Language',
            materials: 'A comfortable reading spot',
            activities: story,
            notes:
                'Age group: ${_body(result, 'Age group') ?? _session.ageBand}. ${result.attribution} Review and edit before saving. This draft is not published.',
            durationMinutes: minutes,
            classroomName: MockTeacherRepository.instance.currentClassroom.name,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const AIAssistantScaffold(
        title: 'AI Story Generator',
        body: AIEmptyState(
          title: 'Parent or teacher account needed',
          message: 'Stories follow the signed-in parent or teacher account.',
        ),
      );
    }

    final result = _readerId == null ? null : _repository.find(_readerId!);
    final validationError =
        _validation ??
        (_controller.phase == AIGenerationPhase.error && !_controller.canRetry
            ? _controller.errorMessage
            : null);

    return AIAssistantScaffold(
      title: 'AI Story Generator',
      actions: [
        IconButton(
          tooltip: 'AI Results'.tr(),
          onPressed: () => openAIResultsPage(context),
          icon: const Icon(Icons.menu_book_rounded),
        ),
      ],
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const _StoryHeader(),
          const SizedBox(height: 16),
          Container(key: _formKey, child: _form(context, validationError)),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('story-create-button'),
            onPressed: _controller.isBusy ? null : () => _create(),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.skyBlueDark,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
            ),
            child: Text(_controller.isBusy ? 'Creating…' : 'Create My Story'),
          ),
          const SizedBox(height: 16),
          if (_controller.isBusy)
            const AILoadingIndicator(label: 'Opening a demo storybook…'),
          if (_controller.canRetry)
            AIErrorState(
              message: _controller.errorMessage ?? 'Please try again.',
              title: _controller.failureTitle,
              onRetry: _retry,
            ),
          if (result != null) ...[
            const SizedBox(height: 8),
            AIStoryReader(
              result: result,
              teacher: _teacher,
              onSave: () => _repository.setSaved(result.id, !result.isSaved),
              onAnother: () => _create(refinement: 'another'),
              onRefine: (key) => _create(refinement: key),
              onReturnToForm: _returnToForm,
              onOpenResults: () => openAIResultsPage(context),
              onPlanner: _teacher ? () => _useInPlanner(result) : null,
            ),
          ],
        ],
      ),
    );
  }

  Widget _form(BuildContext context, String? validationError) {
    final wide =
        MediaQuery.sizeOf(context).width >=
        800 * (MediaQuery.textScalerOf(context).scale(14) / 14);
    return AISectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Story choices', style: AppTextStyles.cardTitle(fontSize: 18)),
          const SizedBox(height: 6),
          Text(
            'These choices shape a sample story. They are not a record about a child.',
            style: AppTextStyles.body(
              color: context.palette.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 14),
          Text('Story theme'.tr(), style: AppTextStyles.bodyMedium(fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in AIStorySession.themes)
                SuggestionChip(
                  key: ValueKey('story-theme-$item'),
                  label: item,
                  icon: _themeIcon(item),
                  selected: _session.theme == item,
                  accent: AppColors.skyBlueDark,
                  onTap: () => _session.selectTheme(item),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Main character', style: AppTextStyles.bodyMedium(fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in AIStorySession.characters)
                _CharacterCard(
                  key: ValueKey('story-character-$item'),
                  label: item,
                  emoji: storyCharacterEmoji(item),
                  selected: _session.character == item,
                  onTap: () => _session.selectCharacter(item),
                ),
            ],
          ),
          if (_session.character == 'Custom Character') ...[
            const SizedBox(height: 8),
            TextField(
              key: const Key('story-custom-name'),
              controller: _customName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Custom character name',
                hintText: 'A name you choose',
              ),
              onChanged: _session.setCustomCharacter,
            ),
          ],
          const SizedBox(height: 14),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _ages()),
                const SizedBox(width: 16),
                Expanded(child: _lengths()),
              ],
            )
          else ...[
            _ages(),
            _lengths(),
          ],
          Text('Learning theme', style: AppTextStyles.bodyMedium(fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in AIStorySession.learningThemes)
                SuggestionChip(
                  key: ValueKey('story-learning-$item'),
                  label: item,
                  selected: _session.learning == item,
                  accent: AppColors.skyBlueDark,
                  onTap: () => _session.selectLearning(item),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Story setting', style: AppTextStyles.bodyMedium(fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in AIStorySession.settings)
                SuggestionChip(
                  key: ValueKey('story-setting-$item'),
                  label: item,
                  selected: _session.setting == item,
                  accent: AppColors.skyBlueDark,
                  onTap: () => _session.selectSetting(item),
                ),
            ],
          ),
          const SizedBox(height: 14),
          AIPromptInput(
            controller: _idea,
            focusNode: _focus,
            label: 'Optional custom idea',
            hint: 'A quiet moon, a garden visit, or leave this blank',
            errorText: validationError,
            onChanged: (value) {
              _session.setIdea(value);
              _controller.clearValidationError();
              if (_validation != null) setState(() => _validation = null);
            },
          ),
        ],
      ),
    );
  }

  Widget _ages() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Child age group',
            style: AppTextStyles.bodyMedium(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in AIStorySession.ageBands)
                SuggestionChip(
                  key: ValueKey('story-age-$item'),
                  label: item,
                  selected: _session.ageBand == item,
                  accent: AppColors.skyBlueDark,
                  onTap: () => _session.selectAge(item),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _lengths() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Story length', style: AppTextStyles.bodyMedium(fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in AIStorySession.lengths)
                SuggestionChip(
                  key: ValueKey('story-length-$item'),
                  label: item,
                  selected: _session.length == item,
                  accent: AppColors.skyBlueDark,
                  onTap: () => _session.selectLength(item),
                ),
            ],
          ),
        ],
      ),
    );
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

class _StoryHeader extends StatelessWidget {
  const _StoryHeader();

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final art = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _StorybookArt(),
        const SizedBox(width: 8),
        SmartNestAIMascot(size: 56, animate: !reduce),
      ],
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AiBadge(label: 'Demonstration'),
        const SizedBox(height: 8),
        Text(
          'AI Story Generator'.tr(),
          style: AppTextStyles.cardTitle(fontSize: 22),
        ),
        const SizedBox(height: 4),
        Text(
          'Every little imagination deserves a story!',
          style: AppTextStyles.body(color: context.palette.textSecondary),
        ),
      ],
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: context.palette.surfaceColors(const [
            Color(0xFFE9F4FF),
            Color(0xFFFFF3E6),
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [art, const SizedBox(height: 12), copy],
            );
          }
          return Row(
            children: [
              art,
              const SizedBox(width: 12),
              Expanded(child: copy),
            ],
          );
        },
      ),
    );
  }
}

class _StorybookArt extends StatefulWidget {
  const _StorybookArt();

  @override
  State<_StorybookArt> createState() => _StorybookArtState();
}

class _StorybookArtState extends State<_StorybookArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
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
        final turn = _controller.value * 0.04;
        return Transform.rotate(angle: turn, child: child);
      },
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Text('📘', style: TextStyle(fontSize: 32)),
      ),
    );
  }
}

class _CharacterCard extends StatelessWidget {
  final String label;
  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  const _CharacterCard({
    super.key,
    required this.label,
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.palette.skyTint : context.palette.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          width: 104,
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.skyBlueDark : context.palette.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppTextStyles.caption(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _themeIcon(String theme) {
  return switch (theme) {
    'Kindness' => Icons.volunteer_activism_rounded,
    'Sharing' => Icons.handshake_rounded,
    'Nature' => Icons.park_rounded,
    'Animals' => Icons.pets_rounded,
    'Adventure' => Icons.explore_rounded,
    'Imagination' => Icons.auto_awesome_rounded,
    'Teamwork' => Icons.groups_rounded,
    'Bedtime' => Icons.bedtime_rounded,
    _ => Icons.favorite_rounded,
  };
}

int _plannerMinutes(String label) {
  if (label.startsWith('2')) return 3;
  if (label.startsWith('6')) return 8;
  return 5;
}
