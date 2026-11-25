import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/services/locale_service.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/models/ai_insight_model.dart';
import '../../../../data/models/child_model.dart';
import '../../../parent/presentation/screens/parent_home_activity_suggestions_screen.dart';
import '../../data/models/ai_feature_type.dart';
import '../../data/models/ai_parent_coach_request.dart';
import '../../data/models/ai_refine_request.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../../domain/ai_account_session.dart';
import '../../domain/parent_ai_context.dart';
import '../controllers/ai_controller.dart';
import '../session/ai_parent_coach_session.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_section_card.dart';
import '../widgets/ai_chat_bubble.dart';
import '../widgets/ai_chat_reply.dart';
import '../widgets/ai_empty_state.dart';
import '../widgets/ai_error_state.dart';
import '../widgets/ai_loading_indicator.dart';
import '../widgets/ai_message_composer.dart';
import '../widgets/ai_parent_answer_card.dart';
import '../widgets/smartnest_ai_mascot.dart';
import '../widgets/suggestion_chip.dart';
import 'ai_results_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class AIParentCoachScreen extends StatefulWidget {
  final String? initialPrompt;
  final Map<String, String> initialParameters;
  final ValueChanged<AIRefineRequest>? onRefine;
  final AIController? assistant;

  const AIParentCoachScreen({
    super.key,
    this.initialPrompt,
    this.initialParameters = const {},
    this.onRefine,
    this.assistant,
  });

  @override
  State<AIParentCoachScreen> createState() => _AIParentCoachScreenState();
}

class _CoachTopic {
  final String label;
  final String keyName;
  final IconData icon;
  final Color color;
  final String starter;

  const _CoachTopic({
    required this.label,
    required this.keyName,
    required this.icon,
    required this.color,
    required this.starter,
  });
}

class _AIParentCoachScreenState extends State<AIParentCoachScreen> {
  static const _topics = [
    _CoachTopic(
      label: 'Learning at Home',
      keyName: 'learning',
      icon: Icons.menu_book_rounded,
      color: AppColors.primarySkyBlue,
      starter: 'What can we learn at home this week?',
    ),
    _CoachTopic(
      label: 'Positive Daily Routines',
      keyName: 'routines',
      icon: Icons.wb_sunny_rounded,
      color: AppColors.softYellow,
      starter: 'Suggest a positive daily routine.',
    ),
    _CoachTopic(
      label: 'Communication & Language',
      keyName: 'language',
      icon: Icons.chat_bubble_rounded,
      color: AppColors.lavender,
      starter: 'How can we enjoy talking and books at home?',
    ),
    _CoachTopic(
      label: 'Creativity & Play',
      keyName: 'creativity',
      icon: Icons.palette_rounded,
      color: AppColors.accentPeach,
      starter: 'What can we make with simple home materials?',
    ),
    _CoachTopic(
      label: 'Building Independence',
      keyName: 'independence',
      icon: Icons.backpack_rounded,
      color: AppColors.secondaryMintGreen,
      starter: 'How can I support small independent choices?',
    ),
    _CoachTopic(
      label: 'Social Skills',
      keyName: 'social',
      icon: Icons.diversity_3_rounded,
      color: AppColors.primarySkyBlue,
      starter: 'How can I support sharing skills?',
    ),
    _CoachTopic(
      label: 'Parent–Teacher Communication',
      keyName: 'teacher',
      icon: Icons.forum_rounded,
      color: AppColors.accentPeach,
      starter: 'How can I talk with the teacher about learning?',
    ),
  ];

  static const _questions = [
    ('reading', 'How can I make reading fun?'),
    ('screens', 'Suggest activities without screens.'),
    ('sharing', 'How can I support sharing skills?'),
    ('play', 'What can we learn through play?'),
    ('bedtime', 'Suggest an easy bedtime routine.'),
    ('nursery', 'How can I help my child prepare for nursery?'),
  ];

  static const _ages = ['2–3 years', '3–4 years', '4–5 years', '5–6 years'];

  final _session = AIParentCoachSession.instance;
  late final AIController _controller;
  final _repository = AIResultRepository.instance;
  final _composer = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = widget.assistant ?? AIController.instance;
    _focus.addListener(() {
      if (_focus.hasFocus) _scrollToEnd();
    });
    _session.addListener(_refresh);
    _controller.addListener(_refresh);
    _repository.addListener(_refresh);
    AiAccountSession.instance.addListener(_refresh);
    final prompt = widget.initialPrompt?.trim();
    if (prompt != null && prompt.isNotEmpty) {
      _composer.text = prompt;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _prepareChild();
    });
  }

  @override
  void dispose() {
    _session.removeListener(_refresh);
    _controller.removeListener(_refresh);
    _repository.removeListener(_refresh);
    AiAccountSession.instance.removeListener(_refresh);
    _composer.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  bool get _allowed =>
      AiAccountSession.instance.allows(AIFeatureType.parentCoaching);

  void _prepareChild() {
    if (!_allowed) {
      return;
    }
    if (!AiAccountSession.instance.isDemonstration) {
      final selected = ParentAiContext.fromChild(
        MockParentRepository.instance.children.isEmpty
            ? null
            : MockParentRepository.instance.currentChild,
      );
      _session.ensureReady(
        childId: 'selected',
        ageBand: selected.ageBand,
        interest: selected.interest,
        greeting: AIParentCoachSession.liveGreeting,
      );
      if (widget.initialParameters.isNotEmpty) {
        _session.applyStored(widget.initialParameters);
      }
      return;
    }
    final children = MockParentRepository.instance.children;
    if (children.isEmpty) {
      _session.ensureReady(
        childId: 'none',
        ageBand: '3–5 years',
        interest: 'Play',
      );
      if (widget.initialParameters.isNotEmpty) {
        _session.applyStored(widget.initialParameters);
      }
      return;
    }
    final current = children.firstWhere(
      (child) => child.id == _session.childId,
      orElse: () => children.first,
    );
    _session.ensureReady(
      childId: current.id,
      ageBand: _ageFor(current),
      interest: current.interests.isEmpty ? 'Play' : current.interests.first,
    );
    if (widget.initialParameters.isNotEmpty) {
      _session.applyStored(widget.initialParameters);
    }
  }

  String _ageFor(ChildModel child) {
    if (child.age <= 2) {
      return '2–3 years';
    }
    if (child.age == 3) {
      return '3–4 years';
    }
    if (child.age == 4) {
      return '4–5 years';
    }
    return '5–6 years';
  }

  Future<void> _ask(String raw, {String refinement = ''}) async {
    if (_controller.isBusy) {
      return;
    }
    final followUp = refinement.isNotEmpty;
    final question = raw.trim();
    if (!followUp) {
      final meaningful = question.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
      if (meaningful.length < 3) {
        setState(() {
          _errorText = 'Add a few words so the coach knows what to suggest.';
        });
        return;
      }
      _session.lastQuestion = question;
      _composer.clear();
      _errorText = null;
    }
    _session.addParentMessage(followUp ? _followUpLabel(refinement) : question);
    _session.addPending(question);
    _scrollToEnd();
    final request = AIParentCoachRequest(
      question: question,
      topic: _session.topic,
      ageBand: _session.ageBand,
      interest: _session.interest,
      refinement: refinement,
    );
    final directive = LocaleService.instance.aiLanguagePromptDirective;
    final result = await _controller.submit(
      type: AIFeatureType.parentCoaching,
      prompt: directive.isNotEmpty
          ? '${request.prompt}$directive'
          : request.prompt,
      parameters: request.parameters,
    );
    if (!mounted) {
      return;
    }
    if (result == null) {
      _session.failPending(
        _controller.errorMessage ??
            (AiAccountSession.instance.isDemonstration
                ? 'The demo coach could not finish that idea. Please try again.'
                : 'The assistant could not finish that request. Please try again.'),
      );
    } else {
      _session.completePending(result, reply: aiChatReplyText(result));
    }
    _scrollToEnd();
  }

  Future<void> _retry() async {
    _session.addPending(_session.lastQuestion);
    _scrollToEnd();
    final result = await _controller.retry();
    if (!mounted) return;
    if (result == null) {
      _session.failPending(
        _controller.errorMessage ??
            'The assistant could not finish that request. Please try again.',
      );
    } else {
      _session.completePending(result, reply: aiChatReplyText(result));
    }
    _scrollToEnd();
  }

  String _questionFor(String resultId) {
    for (final message in _session.messages) {
      if (message.resultId == resultId && message.question != null) {
        return message.question!;
      }
    }
    return _session.lastQuestion;
  }

  String _followUpLabel(String refinement) {
    return switch (refinement) {
      'more' => 'Tell me more',
      'activity' => 'Suggest an activity',
      'simpler' => 'Make it simpler',
      _ => 'Give another example',
    };
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) {
        return;
      }
      final reduce = MediaQuery.disableAnimationsOf(context);
      final target = _scroll.position.maxScrollExtent;
      if (reduce) {
        _scroll.jumpTo(target);
      } else {
        _scroll.animateTo(
          target,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  List<HomeActivitySuggestion> _activitiesFor(AIResult result) {
    final all = MockParentRepository.instance.homeActivities;
    final topic = result.parameters['topic'] ?? '';
    final interest = (result.parameters['interest'] ?? '').toLowerCase();
    final wanted = <String>{};
    if (interest.contains('story') || interest.contains('book')) {
      wanted.add('Language');
    }
    switch (topic) {
      case 'Positive Daily Routines':
        wanted.add('Music');
      case 'Communication & Language':
        wanted.add('Language');
      case 'Creativity & Play':
        wanted.add('Creativity');
      case 'Building Independence':
        wanted.add('Motor Skills');
      case 'Social Skills':
        wanted.add('Social Skills');
      case 'Parent–Teacher Communication':
        wanted.add('Language');
      default:
        wanted.add('Creativity');
    }
    final picked = <HomeActivitySuggestion>[];
    for (final activity in all) {
      if (picked.length >= 3) {
        break;
      }
      if (wanted.contains(activity.category)) {
        picked.add(activity);
      }
    }
    for (final activity in all) {
      if (picked.length >= 3) {
        break;
      }
      if (!picked.any((item) => item.id == activity.id)) {
        picked.add(activity);
      }
    }
    return picked;
  }

  void _selectChild(ChildModel child) {
    final interest = child.interests.contains(_session.interest)
        ? _session.interest
        : (child.interests.isEmpty ? 'Play' : child.interests.first);
    _session.selectChild(
      id: child.id,
      ageBand: _ageFor(child),
      interest: interest,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const AIAssistantScaffold(
        title: 'SmartNest Parent Coach',
        body: AIEmptyState(
          title: 'Parent account needed',
          message: 'Parent Coach is a demo for a signed-in parent. This screen does not switch the account role.',
          icon: Icons.family_restroom_rounded,
        ),
      );
    }

    final children = AiAccountSession.instance.isDemonstration
        ? MockParentRepository.instance.children
        : const <ChildModel>[];
    final selected = children.isEmpty
        ? null
        : children.firstWhere(
            (child) => child.id == _session.childId,
            orElse: () => children.first,
          );
    final interests = AiAccountSession.instance.isDemonstration
        ? (selected == null || selected.interests.isEmpty
              ? ParentAiContext.safeInterests
              : selected.interests)
        : ParentAiContext.safeInterests;

    return AIAssistantScaffold(
      title: 'SmartNest Parent Coach',
      actions: [
        IconButton(
          tooltip: 'AI Results'.tr(),
          onPressed: () => openAIResultsPage(context),
          icon: const Icon(Icons.auto_awesome_outlined),
        ),
      ],
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                _header(context),
                const SizedBox(height: 16),
                AISectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Child context',
                        style: AppTextStyles.cardTitle(fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Choose an age group and a learning interest. Names and health details stay off the request.',
                        style: AppTextStyles.caption(),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final child in children)
                            SuggestionChip(
                              key: Key('coach-child-${child.id}'),
                              label: child.name.split(' ').first,
                              selected: child.id == _session.childId,
                              accent: AppColors.peachDark,
                              onTap: () => _selectChild(child),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final age in _ages)
                            SuggestionChip(
                              key: Key('coach-age-${age.replaceAll('–', '-')}'),
                              label: age,
                              selected: age == _session.ageBand,
                              onTap: () => _session.selectAge(age),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var index = 0; index < interests.length; index++)
                            SuggestionChip(
                              key: Key('coach-interest-$index'),
                              label: interests[index],
                              selected: interests[index] == _session.interest,
                              accent: AppColors.mintGreenDark,
                              onTap: () =>
                                  _session.selectInterest(interests[index]),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Topics', style: AppTextStyles.cardTitle(fontSize: 16)),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final scale =
                        MediaQuery.textScalerOf(context).scale(14) / 14;
                    final cardWidth = width < 640 * scale
                        ? width
                        : (width - 12) / 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final topic in _topics)
                          SizedBox(
                            width: cardWidth,
                            child: _TopicCard(
                              topic: topic,
                              selected: topic.label == _session.topic,
                              onTap: () {
                                _session.selectTopic(topic.label);
                                _ask(topic.starter);
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  'Quick questions',
                  style: AppTextStyles.cardTitle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final question in _questions)
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth,
                            ),
                            child: SuggestionChip(
                              key: Key('coach-q-${question.$1}'),
                              label: question.$2,
                              onTap: () => _ask(question.$2),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                for (final message in _session.messages) ...[
                  if (message.pending)
                    const AILoadingIndicator(label: 'Writing a reply…')
                  else if (message.failed)
                    AIErrorState(
                      title: _controller.failureTitle,
                      message: message.text,
                      onRetry: _controller.canRetry ? _retry : null,
                    )
                  else
                    AIChatBubble(
                      text: message.text,
                      fromUser: message.fromParent,
                      timestamp: DateFormat.jm().format(message.sentAt),
                      senderLabel: message.fromParent ? 'You' : 'SmartNest AI',
                      showMascot: !message.fromParent,
                    ),
                  if (message.resultId != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _answer(message.resultId!),
                    ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
          AiChatComposerDock(
            child: AIMessageComposer(
              controller: _composer,
              focusNode: _focus,
              busy: _controller.isBusy,
              errorText: _errorText,
              hintText: 'Ask a home-learning question',
              labelText: 'Your question',
              onSend: () => _ask(_composer.text),
            ),
          ),
        ],
      ),
    );
  }

  Widget _answer(String resultId) {
    final result = _repository.find(resultId);
    if (result == null) {
      return const SizedBox.shrink();
    }
    return AIParentAnswerCard(
      result: result,
      activities: _activitiesFor(result),
      busy: _controller.isBusy,
      onTellMore: () => _ask(_questionFor(resultId), refinement: 'more'),
      onSuggestActivity: () =>
          _ask(_questionFor(resultId), refinement: 'activity'),
      onSimpler: () => _ask(_questionFor(resultId), refinement: 'simpler'),
      onAnother: () => _ask(_questionFor(resultId), refinement: 'another'),
      onSave: () {
        _repository.setSaved(result.id, !result.isSaved);
        showAISnackBar(
          context,
          result.isSaved
              ? 'Saved advice removed.'
              : 'Saved on this device for this visit.',
        );
      },
      onViewSaved: () => openAIResultsPage(context, savedOnly: true),
      onCopy: () async {
        await Clipboard.setData(ClipboardData(text: result.shareText));
        if (!mounted) {
          return;
        }
        showAISnackBar(
          context,
          AiAccountSession.instance.isDemonstration
              ? 'Guidance copied. It is a demo from sample content.'
              : 'Copied. Review it before you use it.',
        );
      },
      onViewActivity: (activity) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ParentHomeActivitySuggestionsScreen(
              showAppBarBackButton: true,
              demoIdeaTitle: activity.title,
            ),
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context) {
    final live =
        _controller.liveGatewayBound &&
        !AiAccountSession.instance.isDemonstration;
    final art = Row(
      mainAxisSize: MainAxisSize.min,
      children: const [
        _FamilyIllustration(),
        SizedBox(width: 8),
        SmartNestAIMascot(size: 72),
      ],
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SmartNest Parent Coach',
          style: AppTextStyles.screenTitle(fontSize: 26),
        ),
        const SizedBox(height: 4),
        Text(
          'Helping little minds grow together!',
          style: AppTextStyles.body(fontSize: 15),
        ),
        const SizedBox(height: 8),
        AiBadge(label: live ? 'Secure assistant' : 'Demonstration'),
        const SizedBox(height: 6),
        Text(
          live
              ? 'This chat stays on this device for this visit.'
              : AIResult.demoDisclaimer,
          style: AppTextStyles.caption(height: 1.35),
        ),
      ],
    );
    return AISectionCard(
      accent: context.palette.lavender,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [art, const SizedBox(height: 12), copy],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              art,
              const SizedBox(width: 16),
              Expanded(child: copy),
            ],
          );
        },
      ),
    );
  }
}

class _FamilyIllustration extends StatelessWidget {
  const _FamilyIllustration();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Parent and child illustration',
      child: SizedBox(
        width: 86,
        height: 72,
        child: Stack(
          children: const [
            Positioned(
              left: 0,
              bottom: 0,
              child: _Face(emoji: '👩', color: AppColors.accentPeach),
            ),
            Positioned(
              left: 34,
              bottom: 8,
              child: _Face(emoji: '🧒', color: AppColors.primarySkyBlue),
            ),
          ],
        ),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  final String emoji;
  final Color color;

  const _Face({required this.emoji, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.palette.surfaceFor(color),
        shape: BoxShape.circle,
        border: Border.all(color: context.palette.border, width: 2),
      ),
      child: Text(emoji, style: const TextStyle(fontSize: 22)),
    );
  }
}

class _TopicCard extends StatelessWidget {
  final _CoachTopic topic;
  final bool selected;
  final VoidCallback onTap;

  const _TopicCard({
    required this.topic,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? Color.alphaBlend(
              topic.color.withValues(alpha: 0.15),
              context.palette.card,
            )
          : context.palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? context.palette.lavender : context.palette.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        key: Key('coach-topic-${topic.keyName}'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(topic.icon, color: context.palette.textPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  topic.label,
                  style: AppTextStyles.cardTitle(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
