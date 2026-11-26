import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/widgets/ai_badge.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../data/models/development_models.dart';
import '../../data/repositories/development_repository.dart';
import 'development_growth_passport_screen.dart';

import '../../../../core/localization/app_strings.dart';
/// Monthly, observation-based learning report. It deliberately avoids scores.
class DevelopmentMonthlyReportScreen extends StatefulWidget {
  const DevelopmentMonthlyReportScreen({super.key});

  @override
  State<DevelopmentMonthlyReportScreen> createState() =>
      _DevelopmentMonthlyReportScreenState();
}

class _DevelopmentMonthlyReportScreenState
    extends State<DevelopmentMonthlyReportScreen> {
  final _repo = DevelopmentRepository.instance;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String _status = 'Draft';
  String _reflection = '';

  @override
  void initState() {
    super.initState();
    _repo.addListener(_refresh);
  }

  @override
  void dispose() {
    _repo.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  DateTime get _nextMonth => DateTime(_month.year, _month.month + 1);
  DateTime get _previousMonth => DateTime(_month.year, _month.month - 1);
  DateTime get _monthEnd => DateTime(_month.year, _month.month + 1);

  List<ChildObservationModel> get _observations {
    return _repo
        .getFilteredObservations(
          _repo.currentChild.id,
          parentOnly: !_repo.isEducatorView,
        )
        .where(
          (observation) =>
              !observation.date.isBefore(_month) &&
              observation.date.isBefore(_monthEnd) &&
              !observation.isDraft,
        )
        .toList();
  }

  List<GrowthPassportEntry> get _passportEntries {
    return _repo
        .getPassportEntries(_repo.currentChild.id)
        .where(
          (entry) =>
              !entry.date.isBefore(_month) && entry.date.isBefore(_monthEnd),
        )
        .toList();
  }

  List<dynamic> get _activities {
    if (_repo.isLiveMode) return const [];
    return MockParentRepository.instance.dailyActivities
        .where((activity) => activity.childId == _repo.currentChild.id)
        .where(
          (activity) =>
              !activity.date.isBefore(_month) &&
              activity.date.isBefore(_monthEnd),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final child = _repo.currentChild;
    final observations = _observations;
    final entries = _passportEntries;
    final categories = _monthlyCategories(observations);
    final monthLabel = DateFormat('MMMM yyyy').format(_month);
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          key: const Key('monthly_report_back_button'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Monthly Learning Report',
          style: AppTextStyles.sectionHeading(fontSize: 18),
        ),
        actions: [
          TextButton.icon(
            key: const Key('monthly_report_role_toggle'),
            onPressed: _repo.toggleViewRole,
            icon: Icon(
              _repo.isEducatorView
                  ? Icons.school_rounded
                  : Icons.family_restroom_rounded,
            ),
            label: Text(_repo.isEducatorView ? 'Teacher' : 'Parent'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        children: [
          _buildHeader(child, monthLabel),
          const SizedBox(height: 14),
          _buildPeriodSelector(monthLabel),
          const SizedBox(height: 18),
          _sectionTitle('Month at a glance', 'Shared classroom records'),
          const SizedBox(height: 10),
          _buildStats(observations, entries),
          const SizedBox(height: 22),
          _sectionTitle('Learning categories', 'Qualitative classroom moments'),
          const SizedBox(height: 10),
          ...categories.map(_buildCategoryCard),
          const SizedBox(height: 12),
          _sectionTitle('Observation highlights', 'What teachers noticed'),
          const SizedBox(height: 10),
          ...observations.take(5).map(_buildObservationCard),
          if (observations.isEmpty)
            _emptyState('No observations recorded for $monthLabel.'),
          const SizedBox(height: 12),
          _buildActivitySummary(),
          const SizedBox(height: 18),
          _buildVisualizations(observations),
          const SizedBox(height: 18),
          _buildPassportHighlights(entries),
          const SizedBox(height: 18),
          _buildReflection(child, monthLabel),
          const SizedBox(height: 18),
          _buildInsights(child, observations),
          const SizedBox(height: 18),
          _buildSuggestions(child, observations),
          const SizedBox(height: 18),
          _buildPreview(child, monthLabel, observations, entries),
        ],
      ),
    );
  }

  Widget _buildHeader(child, String monthLabel) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF176B87), Color(0xFF2D9B91)],
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'SMARTNEST PRESCHOOL'.tr(),
                style: TextStyle(
                  color: Color(0xFFFFE7A2),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              _statusPill(),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              ChildAvatar(emoji: child.avatarEmoji, radius: 32),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Learning Report'.tr(),
                      style: AppTextStyles.screenTitle(
                        color: Colors.white,
                        fontSize: 23,
                      ),
                    ),
                    Text(
                      child.name,
                      style: AppTextStyles.cardTitle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${child.age} years  •  ${child.className}',
                      style: AppTextStyles.caption(color: Colors.white70),
                    ),
                    Text(
                      'Teacher: ${child.teacherName}',
                      style: AppTextStyles.caption(
                        color: const Color(0xFFFFE7A2),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            monthLabel,
            style: AppTextStyles.body(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          Text(
            'Celebrating a month of learning and discovery!',
            style: AppTextStyles.caption(
              color: Colors.white.withValues(alpha: .88),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill() {
    final color = _status == 'Parent-Visible'
        ? AppColors.mintGreenDark
        : _status == 'Ready for Review'
        ? AppColors.yellowDark
        : AppColors.peachDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: context.palette.card.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        _status,
        style: AppTextStyles.caption(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildPeriodSelector(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        children: [
          IconButton(
            key: const Key('monthly_report_previous_month'),
            tooltip: 'Previous month'.tr(),
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () => setState(() => _month = _previousMonth),
          ),
          Expanded(
            child: InkWell(
              key: const Key('monthly_report_month_picker'),
              onTap: _pickMonth,
              child: Column(
                children: [
                  Text('Reporting period'.tr(), style: AppTextStyles.caption()),
                  Text(
                    label,
                    style: AppTextStyles.cardTitle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            key: const Key('monthly_report_next_month'),
            tooltip: 'Next month'.tr(),
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: () {
              final next = _nextMonth;
              if (!next.isAfter(DateTime.now())) setState(() => _month = next);
            },
          ),
          TextButton(
            key: const Key('monthly_report_current_month'),
            onPressed: () => setState(
              () =>
                  _month = DateTime(DateTime.now().year, DateTime.now().month),
            ),
            child: const Text('Current'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime.now(),
      initialDate: _month,
    );
    if (picked != null) {
      setState(() => _month = DateTime(picked.year, picked.month));
    }
  }

  Widget _sectionTitle(String title, String subtitle) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title, style: AppTextStyles.sectionHeading(fontSize: 20)),
      Flexible(
        child: Text(
          subtitle,
          style: AppTextStyles.caption(),
          textAlign: TextAlign.end,
        ),
      ),
    ],
  );

  Widget _buildStats(
    List<ChildObservationModel> observations,
    List<GrowthPassportEntry> entries,
  ) {
    final categories = observations
        .expand(
          (observation) => [observation.domain, ...observation.categories],
        )
        .map(DevelopmentCategoryType.fromString)
        .toSet()
        .length;
    final stats = [
      (
        'Observations',
        '${observations.length}',
        Icons.visibility_rounded,
        context.palette.skyTint,
        AppColors.skyBlueDark,
      ),
      (
        'Activities',
        _repo.isLiveMode ? '—' : '${_activities.length}',
        Icons.local_activity_rounded,
        context.palette.peachTint,
        AppColors.peachDark,
      ),
      (
        'Categories',
        '$categories',
        Icons.explore_rounded,
        context.palette.mintTint,
        AppColors.mintGreenDark,
      ),
      (
        'Passport',
        '${entries.length}',
        Icons.stars_rounded,
        context.palette.lavenderTint,
        AppColors.lavenderDark,
      ),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: stats
          .map(
            (stat) => SizedBox(
              width: (MediaQuery.sizeOf(context).width - 40) / 2,
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: stat.$4,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(stat.$3, color: stat.$5, size: 22),
                    const SizedBox(width: 9),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stat.$2,
                          style: AppTextStyles.sectionHeading(
                            color: stat.$5,
                            fontSize: 20,
                          ),
                        ),
                        Text(
                          stat.$1,
                          style: AppTextStyles.caption(
                            color: stat.$5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  List<DevelopmentCategorySummary> _monthlyCategories(
    List<ChildObservationModel> observations,
  ) {
    return DevelopmentCategoryType.values.map((type) {
      final matches = observations.where((observation) {
        return DevelopmentCategoryType.fromString(observation.domain) == type ||
            observation.categories
                .map(DevelopmentCategoryType.fromString)
                .contains(type);
      }).toList();
      matches.sort((a, b) => b.date.compareTo(a.date));
      return DevelopmentCategorySummary(
        type: type,
        observationCount: matches.length,
        latestIndicator: matches.isEmpty
            ? LearningObservationIndicator.notObserved
            : matches.first.indicator,
        latestObservationSnippet: matches.isEmpty
            ? 'No observations recorded yet'
            : matches.first.title,
        latestDate: matches.isEmpty ? null : matches.first.date,
      );
    }).toList();
  }

  Widget _buildCategoryCard(DevelopmentCategorySummary summary) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: summary.accentColor.withValues(alpha: .2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: summary.pastelColor,
              shape: BoxShape.circle,
            ),
            child: Text(summary.emoji, style: const TextStyle(fontSize: 23)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        summary.name,
                        style: AppTextStyles.cardTitle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${summary.observationCount}',
                      style: AppTextStyles.cardTitle(
                        color: summary.accentColor,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  summary.latestIndicator.label,
                  style: AppTextStyles.caption(
                    color: summary.latestIndicator.color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  summary.latestObservationSnippet,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body(
                    fontSize: 12,
                    color: context.palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildObservationCard(ChildObservationModel observation) {
    final category = DevelopmentCategoryType.fromString(observation.domain);
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: category.pastelColor,
              shape: BoxShape.circle,
            ),
            child: Text(category.emoji),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        observation.title,
                        style: AppTextStyles.cardTitle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      DateFormat('MMM d').format(observation.date),
                      style: AppTextStyles.caption(fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  observation.associatedActivityTitle ??
                      'Classroom learning experience',
                  style: AppTextStyles.caption(
                    color: category.accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  observation.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body(fontSize: 12),
                ),
                Text(
                  'By ${observation.studentName == _repo.currentChild.name ? _repo.currentChild.teacherName : 'SmartNest teacher'}',
                  style: AppTextStyles.caption(fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitySummary() {
    final activities = _activities;
    final interests = <String>{};
    for (final activity in activities) {
      interests.addAll((activity.skillsPracticed as List<String>));
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.peachTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Classroom activity summary',
            style: AppTextStyles.cardTitle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${activities.length} participation records in this reporting period.',
            style: AppTextStyles.body(fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            interests.isEmpty
                ? 'No activity interests recorded yet.'
                : 'Interests noticed: ${interests.take(5).join(', ')}',
            style: AppTextStyles.caption(
              color: AppColors.peachDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisualizations(List<ChildObservationModel> observations) {
    final counts = <DevelopmentCategoryType, int>{};
    for (final type in DevelopmentCategoryType.values) {
      counts[type] = observations
          .where(
            (observation) =>
                DevelopmentCategoryType.fromString(observation.domain) ==
                    type ||
                observation.categories
                    .map(DevelopmentCategoryType.fromString)
                    .contains(type),
          )
          .length;
    }
    final max = counts.values.fold<int>(0, (a, b) => a > b ? a : b);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Monthly learning patterns',
            style: AppTextStyles.cardTitle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Observation count by learning category',
            style: AppTextStyles.caption(),
          ),
          const SizedBox(height: 12),
          ...counts.entries.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 105,
                    child: Text(
                      item.key.displayName.split(' & ').first,
                      style: AppTextStyles.caption(fontSize: 10),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: max == 0 ? 0 : item.value / max,
                        minHeight: 9,
                        backgroundColor: item.key.pastelColor,
                        color: item.key.accentColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  SizedBox(
                    width: 18,
                    child: Text(
                      '${item.value}',
                      style: AppTextStyles.caption(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPassportHighlights(List<GrowthPassportEntry> entries) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Growth Passport memories',
                style: AppTextStyles.sectionHeading(fontSize: 20),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DevelopmentGrowthPassportScreen(),
                ),
              ),
              child: const Text('Open passport'),
            ),
          ],
        ),
        if (entries.isEmpty)
          _emptyState('No passport memories recorded for this month.')
        else
          ...entries.map(
            (entry) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: entry.category.pastelColor,
                child: Text(entry.stampEmoji),
              ),
              title: Text(
                entry.title,
                style: AppTextStyles.cardTitle(fontSize: 14),
              ),
              subtitle: Text(
                '${DateFormat('MMM d, yyyy').format(entry.date)}  •  ${entry.category.displayName}',
                style: AppTextStyles.caption(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildReflection(child, String monthLabel) {
    final visible = _repo.isEducatorView || _status == 'Parent-Visible';
    final text = _reflection.isNotEmpty
        ? _reflection
        : '${child.name} explored classroom experiences with curiosity this month. We noticed joyful interest in stories, creative materials, and shared projects. These moments are invitations to keep exploring at a comfortable pace.';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.skyTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.rate_review_rounded,
                color: AppColors.skyBlueDark,
              ),
              const SizedBox(width: 8),
              Text(
                'Teacher monthly reflection',
                style: AppTextStyles.cardTitle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            visible ? text : 'This reflection will be available when the report is published.',
            style: AppTextStyles.body(fontSize: 13),
          ),
          if (_repo.isEducatorView) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Edit reflection'),
                  onPressed: _editReflection,
                ),
                DropdownButton<String>(
                  value: _status,
                  items: ['Draft', 'Ready for Review', 'Parent-Visible']
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _status = value!),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Reporting period: $monthLabel',
            style: AppTextStyles.caption(color: AppColors.skyBlueDark),
          ),
        ],
      ),
    );
  }

  Future<void> _editReflection() async {
    final controller = TextEditingController(text: _reflection);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Teacher reflection'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Write a supportive classroom reflection',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text('Save'.tr()),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null) setState(() => _reflection = value);
  }

  Widget _buildInsights(child, List<ChildObservationModel> observations) {
    final categories = observations
        .map(
          (observation) =>
              DevelopmentCategoryType.fromString(observation.domain)
                  .displayName,
        )
        .toSet()
        .take(2)
        .join(' and ');
    final text = observations.isEmpty
        ? 'No classroom records are available for this month yet.'
        : '${child.name} participated in $categories experiences this month. Creative play, shared reading, and gentle conversations may be enjoyable ways to continue these interests at home.';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4EDFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lavender.withValues(alpha: .7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AiBadge(label: 'SIMULATED DEMO'),
          const SizedBox(height: 8),
          Text(
            'SmartNest Learning Insights'.tr(),
            style: AppTextStyles.cardTitle(
              color: AppColors.lavenderDark,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(text, style: AppTextStyles.body(fontSize: 13)),
          const SizedBox(height: 7),
          Text(
            'Generated from documented records. Teacher review is required before parent visibility.',
            style: AppTextStyles.caption(
              color: AppColors.lavenderDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions(child, List<ChildObservationModel> observations) {
    if (_repo.isLiveMode) return _emptyState('No reviewed home learning invitations have been recorded.');
    final suggestions = [
      ('Rainbow story collage', '15 min', 'Paper, crayons, picture books'),
      ('Treasure basket sort', '10 min', 'Safe household objects, small bowl'),
      ('Nature texture hunt', '20 min', 'Paper, crayons, leaves'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Home learning invitations',
          style: AppTextStyles.sectionHeading(fontSize: 20),
        ),
        const SizedBox(height: 4),
        Text(
          'Optional, playful ways to continue documented interests.',
          style: AppTextStyles.caption(),
        ),
        const SizedBox(height: 9),
        ...suggestions.map(
          (suggestion) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Text('🌱', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        suggestion.$1,
                        style: AppTextStyles.cardTitle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${suggestion.$2}  •  ${suggestion.$3}',
                        style: AppTextStyles.caption(),
                      ),
                      Text(
                        'Objective: explore ideas through relaxed play.',
                        style: AppTextStyles.caption(
                          color: AppColors.mintGreenDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPreview(
    child,
    String monthLabel,
    List<ChildObservationModel> observations,
    List<GrowthPassportEntry> entries,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.description_rounded,
                color: AppColors.skyBlueDark,
              ),
              const SizedBox(width: 8),
              Text(
                'Parent report preview',
                style: AppTextStyles.sectionHeading(fontSize: 18),
              ),
            ],
          ),
          const Divider(height: 24),
          Text(
            'SmartNest Preschool  •  $monthLabel',
            style: AppTextStyles.caption(
              color: AppColors.skyBlueDark,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            child.name,
            style: AppTextStyles.cardTitle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            '${observations.length} documented observations  •  ${entries.length} passport memories',
            style: AppTextStyles.body(fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            'This preview celebrates recorded classroom experiences and is not a formal developmental assessment.',
            style: AppTextStyles.body(fontSize: 12, color: context.palette.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(String text) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: context.palette.card,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(text, style: AppTextStyles.caption()),
  );
}
