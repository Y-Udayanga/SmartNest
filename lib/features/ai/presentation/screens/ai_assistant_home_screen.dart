import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/services/role_navigation_service.dart';
import '../../domain/ai_account_session.dart';
import '../controllers/ai_controller.dart';
import '../../data/models/ai_result.dart';
import '../../data/repositories/ai_result_repository.dart';
import '../../domain/ai_audience_context.dart';
import '../../domain/ai_feature_access.dart';
import '../../domain/ai_prompt_suggestions.dart';
import '../navigation/ai_feature_pages.dart';
import '../widgets/ai_assistant_scaffold.dart';
import '../widgets/ai_empty_state.dart';
import '../widgets/ai_feature_card.dart';
import '../widgets/ai_recommendation_card.dart';
import '../widgets/ai_welcome_header.dart';
import '../widgets/smartnest_ai_mascot.dart';
import '../widgets/suggestion_chip.dart';
import 'ai_results_screen.dart';

class AIAssistantHomeScreen extends StatefulWidget {
  const AIAssistantHomeScreen({super.key});

  @override
  State<AIAssistantHomeScreen> createState() => _AIAssistantHomeScreenState();
}

class _AIAssistantHomeScreenState extends State<AIAssistantHomeScreen> {
  final _inspirationKey = GlobalKey();
  final _repository = AIResultRepository.instance;

  @override
  void initState() {
    super.initState();
    _repository.addListener(_refresh);
    AiAccountSession.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    _repository.removeListener(_refresh);
    AiAccountSession.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    final hello = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    return '$hello, ${AIAudienceContext.displayName}';
  }

  void _showAccount() {
    final user = AiAccountSession.instance.account;
    if (user == null) {
      RoleNavigationService.navigateToLogin(context);
      return;
    }
    final roleLabel = user.role?.label ?? 'Unverified role';
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(user.fullName),
          content: Text(
            '$roleLabel\n${user.email}\n\nAI tools follow the signed-in role from the account session. This screen cannot switch roles.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _scrollToInspiration() {
    final target = _inspirationKey.currentContext;
    if (target == null) return;
    final reduce = MediaQuery.disableAnimationsOf(context);
    Scrollable.ensureVisible(
      target,
      duration: reduce ? Duration.zero : const Duration(milliseconds: 280),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AiAccountSession.instance.account;
    final role = user?.role;
    final missingNursery =
        user != null && user.trusted && !user.hasNursery && role != UserRole.admin;
    final showTools =
        user != null &&
        role != null &&
        role != UserRole.admin &&
        !missingNursery;
    final features = showTools
        ? AIFeatureAccess.forRole(role)
        : AIFeatureAccess.forRole(null);
    final suggestions = AIPromptSuggestions.forRole(showTools ? role : null);
    final owned = _repository.resultsFor(user?.id);
    final recent = owned.take(3).toList(growable: false);
    final saved = _repository
        .savedFor(user?.id)
        .take(3)
        .toList(growable: false);

    return AIAssistantScaffold(
      title: 'AI Assistant',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          AIWelcomeHeader(
            greeting: _greeting,
            avatarEmoji: user == null ? '👤' : AIAudienceContext.avatarEmoji,
            onAvatarTap: _showAccount,
          ),
          const SizedBox(height: 16),
          const _IntroCard(),
          const SizedBox(height: 18),
          if (user == null)
            AIEmptyState(
              title: 'Sign in to see your tools',
              message: 'Activity ideas, stories, and coaching follow the signed-in parent or teacher account.',
              actionLabel: 'Sign in',
              onAction: () => RoleNavigationService.navigateToLogin(context),
            )
          else if (role == null)
            const AIEmptyState(
              title: 'Verified role required',
              message:
                  'This account has no parent or teacher role on its sign-in token. A role picked in the app is not used.',
            )
          else if (missingNursery)
            const AIEmptyState(
              title: 'Nursery assignment required',
              message:
                  'The signed-in account is missing a nursery assignment.',
            )
          else if (role == UserRole.admin)
            const _AdminNotice()
          else ...[
            SectionHeader(
              title: 'Your AI tools',
              icon: Icons.auto_awesome_rounded,
              iconColor: AppColors.lavenderDark,
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 720;
                final cards = [
                  for (var i = 0; i < features.length; i++)
                    AIFeatureCard(
                      key: ValueKey('ai-feature-${features[i].name}'),
                      feature: features[i],
                      index: i,
                      onTap: () => openAIFeaturePage(context, features[i]),
                    ),
                ];
                if (!wide) {
                  return Column(
                    children: [
                      for (final card in cards) ...[
                        card,
                        const SizedBox(height: 12),
                      ],
                    ],
                  );
                }
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final card in cards)
                      SizedBox(
                        width: (constraints.maxWidth - 12) / 2,
                        child: card,
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            SectionHeader(
              key: _inspirationKey,
              title: 'Need Some Inspiration?',
              icon: Icons.lightbulb_outline_rounded,
              iconColor: AppColors.yellowDark,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final suggestion in suggestions)
                  SuggestionChip(
                    key: ValueKey('ai-chip-${suggestion.label}'),
                    label: suggestion.label,
                    onTap: () => openAIFeaturePage(
                      context,
                      suggestion.feature,
                      initialPrompt: suggestion.prompt,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Recent AI results',
            actionText: user == null ? null : 'View all',
            onActionTap: user == null ? null : () => openAIResultsPage(context),
            icon: Icons.history_rounded,
            iconColor: AppColors.skyBlueDark,
          ),
          if (recent.isEmpty)
            AIEmptyState(
              compact: true,
              title:
                  AIController.instance.liveGatewayBound &&
                      !AiAccountSession.instance.isDemonstration
                  ? 'No results yet'
                  : 'No demo results yet',
              message: role == UserRole.admin
                  ? 'Administrator accounts keep nursery records separate from assistant ideas.'
                  : AIController.instance.liveGatewayBound &&
                        !AiAccountSession.instance.isDemonstration
                  ? 'Ideas you generate during this visit appear here.'
                  : 'Your sample ideas will show up here after you generate one.',
              actionLabel: suggestions.isEmpty ? null : 'See inspiration',
              onAction: suggestions.isEmpty ? null : _scrollToInspiration,
            )
          else
            for (final result in recent)
              AIRecommendationCard(
                result: result,
                onOpen: () => openAIResultDetail(context, result.id),
                onSaveToggle: () => _toggleSave(result),
              ),
          const SizedBox(height: 8),
          SectionHeader(
            title: 'Saved recommendations',
            subtitle: 'Kept on this device for this visit',
            actionText: user == null ? null : 'View all',
            onActionTap: user == null
                ? null
                : () => openAIResultsPage(context, savedOnly: true),
            icon: Icons.bookmark_outline_rounded,
            iconColor: AppColors.lavenderDark,
          ),
          if (saved.isEmpty)
            const AIEmptyState(
              compact: true,
              title: 'Nothing saved yet',
              message:
                  'Save a suggestion to find it quickly during this session.',
            )
          else
            for (final result in saved)
              AIRecommendationCard(
                result: result,
                onOpen: () => openAIResultDetail(context, result.id),
                onSaveToggle: () => _toggleSave(result),
              ),
          const SizedBox(height: 12),
          const _UsageCard(),
        ],
      ),
    );
  }

  void _toggleSave(AIResult result) {
    final next = !result.isSaved;
    _repository.setSaved(result.id, next);
    showAISnackBar(
      context,
      next
          ? 'Saved on this device for this session.'
          : 'Removed from saved ideas.',
    );
  }
}

void openAIHome(BuildContext context) {
  Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const AIAssistantHomeScreen()));
}

class _IntroCard extends StatelessWidget {
  const _IntroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF7F2FF), Color(0xFFF3F9FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.lavender.withValues(alpha: 0.8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SmartNestAIMascot(size: 84),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AiBadge(
                  label:
                      AIController.instance.liveGatewayBound &&
                          !AiAccountSession.instance.isDemonstration
                      ? 'Secure assistant'
                      : 'Demonstration',
                ),
                const SizedBox(height: 8),
                Text(
                  'Meet Your SmartNest AI Buddy!',
                  style: AppTextStyles.cardTitle(fontSize: 18),
                ),
                const SizedBox(height: 6),
                Text(
                  'Discover fun activities, creative stories, and helpful educational ideas.',
                  style: AppTextStyles.body(fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 8),
                Text(
                  AIController.instance.liveGatewayBound &&
                          !AiAccountSession.instance.isDemonstration
                      ? 'This visit keeps the conversation on this device.'
                      : AIResult.demoDisclaimer,
                  style: AppTextStyles.caption(color: AppColors.lavenderDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminNotice extends StatelessWidget {
  const _AdminNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Text(
        'AI activity, story, and coaching tools are for parent and teacher accounts. Administrator access stays with nursery records.',
        style: AppTextStyles.body(fontSize: 14.5, height: 1.4),
      ),
    );
  }
}

class _UsageCard extends StatelessWidget {
  const _UsageCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.yellowLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.softYellow),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Before you use an idea',
            style: AppTextStyles.cardTitle(fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            AIController.instance.liveGatewayBound
                ? 'Suggestions come from the secure assistant. An adult should review every idea before children try it. Do not include a child\'s name, contact details, or health information.'
                : 'AI responses are simulated in this demonstration. Teachers and parents should review every suggestion before use. Keep children\'s personal information out of prompts.',
            style: AppTextStyles.body(fontSize: 14, height: 1.4),
          ),
        ],
      ),
    );
  }
}
