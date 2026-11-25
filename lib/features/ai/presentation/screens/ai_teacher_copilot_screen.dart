import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/services/locale_service.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/classroom_model.dart';
import '../../../../data/models/lesson_plan_model.dart';
import '../../domain/ai_account_session.dart';
import '../../../teacher/presentation/screens/teacher_lesson_plans_screen.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_refine_request.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../../domain/ai_audience_context.dart';
import '../controllers/ai_controller.dart';
import '../session/ai_copilot_session.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_chat_bubble.dart';
import '../widgets/ai_chat_reply.dart';
import '../widgets/ai_empty_state.dart';
import '../widgets/ai_error_state.dart';
import '../widgets/ai_loading_indicator.dart';
import '../widgets/ai_message_composer.dart';
import '../widgets/ai_teaching_answer_card.dart';
import '../widgets/smartnest_ai_mascot.dart';
import '../widgets/suggestion_chip.dart';
import 'ai_result_detail_screen.dart';
import 'ai_results_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class _CopilotPrompt {
  final String label;
  final String prompt;

  const _CopilotPrompt(this.label, this.prompt);
}

const List<_CopilotPrompt> _quickPrompts = [
  _CopilotPrompt(
    'Create a counting lesson',
    'Suggest a fun counting activity for four-year-olds.',
  ),
  _CopilotPrompt(
    'Suggest indoor activities',
    'Suggest indoor activities for a rainy classroom morning.',
  ),
  _CopilotPrompt(
    'Plan a storytelling session',
    'Plan a storytelling session for circle time.',
  ),
  _CopilotPrompt(
    'Encourage group participation',
    'Suggest ways to encourage group participation.',
  ),
  _CopilotPrompt(
    'Prepare a weekly learning theme',
    'Prepare a weekly learning theme for the class.',
  ),
  _CopilotPrompt(
    'Suggest art activities',
    'Suggest art activities using large, safe materials.',
  ),
  _CopilotPrompt(
    'Explain a concept',
    'Explain one classroom concept in simple words a teacher can say aloud.',
  ),
  _CopilotPrompt(
    'Creative learning strategy',
    'Suggest a creative learning strategy for circle time using large materials.',
  ),
];

const Map<String, String> _refinementLabels = {
  'simpler': 'Make it simpler',
  'creative': 'Make it more creative',
  'fewer': 'Use fewer materials',
  'younger': 'Adapt for younger children',
  'another': 'Suggest another idea',
};

class AITeacherCopilotScreen extends StatefulWidget {
  final String? initialPrompt;
  final Map<String, String> initialParameters;
  final ValueChanged<AIRefineRequest>? onRefine;
  final AIController? assistant;

  const AITeacherCopilotScreen({
    super.key,
    this.initialPrompt,
    this.initialParameters = const {},
    this.onRefine,
    this.assistant,
  });

  @override
  State<AITeacherCopilotScreen> createState() => _AITeacherCopilotScreenState();
}

class _AITeacherCopilotScreenState extends State<AITeacherCopilotScreen> {
  final _composer = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  late final AIController _controller;
  final _session = AICopilotSession.instance;
  final _repository = AIResultRepository.instance;
  final _teacherRepo = MockTeacherRepository.instance;
  String? _validation;

  bool get _allowed =>
      AiAccountSession.instance.allows(AIFeatureType.teacherCopilot);

  @override
  void initState() {
    super.initState();
    _controller = widget.assistant ?? AIController.instance;
    _composer.text = widget.initialPrompt ?? '';
    _session.ensureReady(
      seedGreeting: AiAccountSession.instance.isDemonstration,
    );
    _focus.addListener(() {
      if (_focus.hasFocus) _scrollToEnd();
    });
    if (widget.initialParameters.isNotEmpty) {
      _session.applyStored(widget.initialParameters);
    }
    _controller.prepareForScreen();
    _controller.addListener(_refresh);
    _session.addListener(_refresh);
    _repository.addListener(_refresh);
    _teacherRepo.addListener(_refresh);
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    _session.removeListener(_refresh);
    _repository.removeListener(_refresh);
    _teacherRepo.removeListener(_refresh);
    _composer.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send({String? prompt, String refinement = ''}) async {
    if (!_allowed) {
      setState(
        () => _validation =
            'This assistant is not available for the current account.',
      );
      return;
    }
    final text = (prompt ?? _composer.text).trim();
    if (text.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').length < 3) {
      setState(
        () => _validation =
            'Add a few words so the assistant knows what to suggest.',
      );
      return;
    }
    if (refinement.isNotEmpty) {
      _session.applyRefinement(refinement);
    }
    final visible = refinement.isEmpty
        ? text
        : _refinementLabels[refinement] ?? text;
    _session.addMessage(fromUser: true, text: visible);
    if (prompt == null) _composer.clear();
    setState(() => _validation = null);
    _scrollToEnd();
    final directive = LocaleService.instance.aiLanguagePromptDirective;
    final result = await _controller.submit(
      type: AIFeatureType.teacherCopilot,
      prompt: directive.isNotEmpty ? '$text$directive' : text,
      parameters: _session.parameters(refinement: refinement),
    );
    if (!mounted || result == null) {
      if (_controller.errorMessage != null && !_controller.canRetry) {
        setState(() => _validation = _controller.errorMessage);
      }
      _scrollToEnd();
      return;
    }
    _session.addMessage(
      fromUser: false,
      text: aiChatReplyText(result),
      resultId: result.id,
    );
    _scrollToEnd();
  }

  Future<void> _retry() async {
    final result = await _controller.retry();
    if (!mounted || result == null) return;
    setState(() => _validation = null);
    _session.addMessage(
      fromUser: false,
      text: aiChatReplyText(result),
      resultId: result.id,
    );
    _scrollToEnd();
  }

  Future<void> _refine(AIResult result, String refinement) {
    return _send(prompt: result.promptSnapshot, refinement: refinement);
  }

  Future<void> _openResult(String id) async {
    final refine = await Navigator.of(context).push<AIRefineRequest>(
      MaterialPageRoute(builder: (_) => AIResultDetailScreen(resultId: id)),
    );
    if (!mounted || refine == null) return;
    if (refine.type == AIFeatureType.teacherCopilot) {
      _session.applyStored(refine.parameters);
      _composer.text = refine.prompt;
      _focus.requestFocus();
      return;
    }
    widget.onRefine?.call(refine);
  }

  void _useInPlanner(AIResult result) {
    final materials = _bullets(result, 'Materials').join(', ');
    final steps = _bullets(result, 'Steps').join('\n');
    final objectives = _bullets(result, 'Learning objectives').join('\n');
    final tips = _bullets(result, 'Teacher tips').join(' ');
    final age =
        _body(result, 'Age group') ??
        result.parameters['ageBand'] ??
        _session.ageBand;
    final durationLabel =
        _body(result, 'Duration') ??
        result.parameters['duration'] ??
        _session.duration;
    final minutes =
        int.tryParse(
          RegExp(r'\d+').firstMatch(durationLabel)?.group(0) ?? '',
        ) ??
        15;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TeacherLessonPlansScreen(
          showAppBarBackButton: true,
          draftPrefill: LessonPlanDraftPrefill(
            title: result.title,
            theme: result.parameters['category'] ?? _session.category,
            objective: objectives.isEmpty ? result.content : objectives,
            category: result.parameters['category'] ?? _session.category,
            materials: materials.isEmpty
                ? 'Large classroom materials'
                : materials,
            activities: steps.isEmpty ? result.content : steps,
            notes:
                'Age group: $age. $tips ${result.attribution} Review and edit before saving. This draft is not published.',
            durationMinutes: minutes,
            classroomName:
                result.parameters['classroom'] ?? _session.classroom.name,
          ),
        ),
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

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const AIAssistantScaffold(
        title: 'AI Teacher Copilot',
        body: AIEmptyState(
          title: 'Teacher account needed',
          message:
              'The classroom copilot follows the signed-in teacher account.',
        ),
      );
    }

    final reduce = MediaQuery.disableAnimationsOf(context);
    return AIAssistantScaffold(
      title: 'AI Teacher Copilot',
      actions: [
        IconButton(
          tooltip: 'Saved ideas',
          onPressed: () => openAIResultsPage(context, savedOnly: true),
          icon: const Icon(Icons.bookmarks_rounded),
        ),
      ],
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              children: [
                _CopilotHeader(),
                const SizedBox(height: 12),
                _contextPanel(_teacherRepo.classrooms),
                const SizedBox(height: 12),
                Text(
                  'Quick ideas',
                  style: AppTextStyles.bodyMedium(fontSize: 14),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _quickPrompts.length; i++)
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: reduce ? 1 : 0, end: 1),
                        duration: reduce
                            ? Duration.zero
                            : Duration(milliseconds: 220 + i * 40),
                        builder: (context, value, child) =>
                            Opacity(opacity: value, child: child),
                        child: SuggestionChip(
                          key: ValueKey(
                            'copilot-chip-${_quickPrompts[i].label}',
                          ),
                          label: _quickPrompts[i].label,
                          accent: AppColors.mintGreenDark,
                          onTap: () {
                            _composer.text = _quickPrompts[i].prompt;
                            _controller.clearValidationError();
                            setState(() => _validation = null);
                            _focus.requestFocus();
                          },
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_session.messages.isEmpty)
                  const AIEmptyState(
                    title: 'Start a classroom conversation',
                    message: 'Ask for a lesson, a teaching tip, an activity, or a story. Replies stay on this device for this visit.',
                  ),
                for (final message in _session.messages) ...[
                  AIChatBubble(
                    text: message.text,
                    fromUser: message.fromUser,
                    senderLabel: message.fromUser ? 'You' : 'SmartNest AI',
                    timestamp: DateFormat('h:mm a').format(message.sentAt),
                    avatarEmoji: message.fromUser
                        ? AIAudienceContext.avatarEmoji
                        : null,
                    showMascot: !message.fromUser,
                  ),
                  if (message.resultId != null &&
                      _repository.find(message.resultId!) != null)
                    AITeachingAnswerCard(
                      result: _repository.find(message.resultId!)!,
                      onRefine: (refinement) => _refine(
                        _repository.find(message.resultId!)!,
                        refinement,
                      ),
                      onSaveToggle: () {
                        final result = _repository.find(message.resultId!)!;
                        final next = !result.isSaved;
                        _repository.setSaved(result.id, next);
                        showAISnackBar(
                          context,
                          next
                              ? 'Saved on this device for this session.'
                              : 'Removed from saved ideas.',
                        );
                      },
                      onOpen: () => _openResult(message.resultId!),
                      onViewSaved: () =>
                          openAIResultsPage(context, savedOnly: true),
                      onUseInPlanner: () =>
                          _useInPlanner(_repository.find(message.resultId!)!),
                    ),
                  const SizedBox(height: 12),
                ],
                if (_controller.isBusy)
                  const AILoadingIndicator(label: 'Writing a reply…'),
                if (_controller.canRetry)
                  AIErrorState(
                    message: _controller.errorMessage ?? 'Please try again.',
                    title: _controller.failureTitle,
                    onRetry: _retry,
                  ),
              ],
            ),
          ),
          AiChatComposerDock(
            child: AIMessageComposer(
              controller: _composer,
              focusNode: _focus,
              busy: _controller.isBusy,
              errorText: _validation,
              hintText: 'Ask for a lesson, activity, or story',
              onChanged: (_) {
                if (_validation != null) setState(() => _validation = null);
              },
              onSend: () => _send(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _contextPanel(List<ClassroomModel> rooms) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Teaching context',
            style: AppTextStyles.cardTitle(fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            AiAccountSession.instance.isDemonstration
                ? 'These choices shape the sample plan. They are not a record about a named child.'
                : 'These choices travel with the lesson request. They are not a record about a named child.',
            style: AppTextStyles.caption(),
          ),
          const SizedBox(height: 8),
          Text('Classroom'.tr(), style: AppTextStyles.bodyMedium(fontSize: 13.5)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final room in rooms)
                SuggestionChip(
                  key: ValueKey('copilot-classroom-${room.name}'),
                  label: room.name,
                  selected: _session.classroomId == room.id,
                  accent: AppColors.mintGreenDark,
                  onTap: () => _session.selectClassroom(room),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Age range', style: AppTextStyles.bodyMedium(fontSize: 13.5)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final age in AICopilotSession.ageBands)
                SuggestionChip(
                  label: age,
                  selected: _session.ageBand == age,
                  accent: AppColors.skyBlueDark,
                  onTap: () => _session.selectAge(age),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Learning category'.tr(),
            style: AppTextStyles.bodyMedium(fontSize: 13.5),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in AICopilotSession.categories)
                SuggestionChip(
                  label: category,
                  selected: _session.category == category,
                  accent: AppColors.lavenderDark,
                  onTap: () => _session.selectCategory(category),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Available materials',
            style: AppTextStyles.bodyMedium(fontSize: 13.5),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final material in AICopilotSession.materialChoices)
                SuggestionChip(
                  label: material,
                  selected: _session.materials.contains(material),
                  accent: AppColors.peachDark,
                  onTap: () => _session.toggleMaterial(material),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Activity duration'.tr(),
            style: AppTextStyles.bodyMedium(fontSize: 13.5),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final duration in AICopilotSession.durations)
                SuggestionChip(
                  label: duration,
                  selected: _session.duration == duration,
                  accent: AppColors.yellowDark,
                  onTap: () => _session.selectDuration(duration),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CopilotHeader extends StatelessWidget {
  const _CopilotHeader();

  @override
  Widget build(BuildContext context) {
    final live =
        AIController.instance.liveGatewayBound &&
        !AiAccountSession.instance.isDemonstration;
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AiBadge(label: live ? 'Secure assistant' : 'Demonstration'),
        const SizedBox(height: 6),
        Text(
          'AI Teacher Copilot'.tr(),
          style: AppTextStyles.cardTitle(fontSize: 18),
        ),
        const SizedBox(height: 2),
        Text(
          'Your creative classroom companion!',
          style: AppTextStyles.body(fontSize: 13.5, height: 1.4),
        ),
        const SizedBox(height: 4),
        Text(
          live
              ? 'This chat stays on this device for this visit.'
              : 'Sample ideas stay on this device for this visit.',
          style: AppTextStyles.caption(height: 1.35),
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: context.palette.surfaceColors(const [
            Color(0xFFDCC7FF),
            Color(0xFFBDECCB),
            Color(0xFFFFF9F2),
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 420) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SmartNestAIMascot(size: 72),
                const SizedBox(height: 12),
                copy,
              ],
            );
          }
          return Row(
            children: [
              const SmartNestAIMascot(size: 72),
              const SizedBox(width: 12),
              Expanded(child: copy),
            ],
          );
        },
      ),
    );
  }
}
