import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../data/models/development_models.dart';
import '../../data/repositories/development_repository.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
/// A scrapbook-like learning portfolio. Entries describe experiences, not scores.
class DevelopmentGrowthPassportScreen extends StatefulWidget {
  const DevelopmentGrowthPassportScreen({super.key});

  @override
  State<DevelopmentGrowthPassportScreen> createState() =>
      _DevelopmentGrowthPassportScreenState();
}

class _DevelopmentGrowthPassportScreenState
    extends State<DevelopmentGrowthPassportScreen> {
  final _repo = DevelopmentRepository.instance;
  final _searchController = TextEditingController();
  final _selectedCategories = <DevelopmentCategoryType>{};
  String _dateFilter = 'All dates';
  bool _recentFirst = true;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_refresh);
    _searchController.addListener(_refresh);
  }

  @override
  void dispose() {
    _repo.removeListener(_refresh);
    _searchController
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  List<GrowthPassportEntry> get _entries {
    final query = _searchController.text.trim().toLowerCase();
    final now = DateTime.now();
    final result = _repo.getPassportEntries(_repo.currentChild.id).where((entry) {
      final matchesText = query.isEmpty || entry.title.toLowerCase().contains(query);
      final matchesCategory = _selectedCategories.isEmpty ||
          _selectedCategories.contains(entry.category);
      final matchesDate = _dateFilter == 'All dates' ||
          (_dateFilter == 'This month' &&
              entry.date.year == now.year && entry.date.month == now.month) ||
          (_dateFilter == 'Last 30 days' && now.difference(entry.date).inDays <= 30);
      return matchesText && matchesCategory && matchesDate;
    }).toList();
    result.sort((a, b) => _recentFirst
        ? b.date.compareTo(a.date)
        : a.date.compareTo(b.date));
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final child = _repo.currentChild;
    final entries = _entries;
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back'.tr(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Growth Passport'.tr(), style: AppTextStyles.sectionHeading(fontSize: 18)),
        actions: [
          TextButton.icon(
            key: const Key('passport_role_toggle'),
            onPressed: _repo.toggleViewRole,
            icon: Icon(_repo.isEducatorView
                ? Icons.school_rounded
                : Icons.family_restroom_rounded, size: 18),
            label: Text(_repo.isEducatorView ? 'Teacher view' : 'Parent view'),
          ),
        ],
      ),
      floatingActionButton: _repo.isEducatorView
          ? FloatingActionButton.extended(
              key: const Key('passport_add_entry'),
              backgroundColor: AppColors.peachDark,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: Text('Add entry'.tr()),
              onPressed: () => _showEntryForm(),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          _buildWelcome(child),
          const SizedBox(height: 18),
          _buildStats(entries),
          const SizedBox(height: 24),
          _buildSectionTitle('Learning memories', 'Little moments, kept close'),
          const SizedBox(height: 10),
          _buildFilters(),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            _emptyState(child.name)
          else
            ...entries.map(_buildTimelineEntry),
          const SizedBox(height: 16),
          _buildStickers(entries),
          const SizedBox(height: 20),
          _buildGallery(),
        ],
      ),
    );
  }

  Widget _buildWelcome(dynamic child) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF176B87), Color(0xFF2D9B91)]),
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [BoxShadow(color: Color(0x24176B87), blurRadius: 18, offset: Offset(0, 8))],
      ),
      child: Stack(
        children: [
          Positioned(right: 0, top: 0, child: Text('✦  ✧', style: TextStyle(color: Colors.white.withValues(alpha: .5), fontSize: 30))),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Text('MY PASSPORT', style: TextStyle(color: Color(0xFFFFE7A2), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
              const Spacer(),
              Text('SMARTNEST PRESCHOOL'.tr(), style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(shape: BoxShape.circle, color: context.palette.card, border: Border.all(color: const Color(0xFFFFE7A2), width: 3)), child: ChildAvatar(emoji: child.avatarEmoji, radius: 34)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('My Growth Passport', style: AppTextStyles.screenTitle(color: Colors.white, fontSize: 25)),
                const SizedBox(height: 3),
                Text(child.name, style: AppTextStyles.cardTitle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                Text('${child.age} years  •  ${child.className}', style: AppTextStyles.caption(color: Colors.white.withValues(alpha: .86))),
                Text(child.nurseryName, style: AppTextStyles.caption(color: const Color(0xFFFFE7A2))),
              ])),
            ]),
            const SizedBox(height: 16),
            Text('Every little step is worth celebrating!', style: AppTextStyles.body(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
          ]),
        ],
      ),
    );
  }

  Widget _buildStats(List<GrowthPassportEntry> entries) {
    final categories = entries.map((entry) => entry.category).toSet().length;
    return Row(children: [
      _stat('Memories', '${entries.length}', Icons.auto_stories_rounded, context.palette.skyTint, AppColors.skyBlueDark),
      _stat('Milestones', '${entries.length}', Icons.stars_rounded, context.palette.peachTint, AppColors.peachDark),
      _stat('Categories', '$categories', Icons.explore_rounded, context.palette.mintTint, AppColors.mintGreenDark),
      _stat('Projects', '${entries.where((e) => e.category == DevelopmentCategoryType.creativityAndImagination).length}', Icons.palette_rounded, context.palette.lavenderTint, AppColors.lavenderDark),
    ]);
  }

  Widget _stat(String label, String value, IconData icon, Color background, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 7),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppTextStyles.cardTitle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption(fontSize: 10, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(title, style: AppTextStyles.sectionHeading(fontSize: 20)), Text(subtitle, style: AppTextStyles.caption())]);

  Widget _buildFilters() {
    final chips = DevelopmentCategoryType.values.map((category) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: FilterChip(
            selected: _selectedCategories.contains(category),
            label: Text(category.displayName.split(' & ').first),
            avatar: Text(category.emoji),
            onSelected: (selected) => setState(() => selected
                ? _selectedCategories.add(category)
                : _selectedCategories.remove(category)),
          ),
        )).toList();
    return Column(children: [
      TextField(controller: _searchController, decoration: InputDecoration(prefixIcon: const Icon(Icons.search_rounded), hintText: 'Search a milestone', filled: true, fillColor: context.palette.card, contentPadding: const EdgeInsets.symmetric(vertical: 4), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
      const SizedBox(height: 9),
      SizedBox(height: 38, child: ListView(scrollDirection: Axis.horizontal, children: chips)),
      Row(children: [
        DropdownButton<String>(value: _dateFilter, underline: const SizedBox(), items: ['All dates', 'This month', 'Last 30 days'].map((value) => DropdownMenuItem(value: value, child: Text(value, style: AppTextStyles.caption()))).toList(), onChanged: (value) => setState(() => _dateFilter = value!)),
        const Spacer(),
        Text(_recentFirst ? 'Recent' : 'Oldest', style: AppTextStyles.caption()),
        IconButton(tooltip: 'Change order', icon: Icon(_recentFirst ? Icons.south_rounded : Icons.north_rounded, size: 18), onPressed: () => setState(() => _recentFirst = !_recentFirst)),
      ]),
    ]);
  }

  Widget _buildTimelineEntry(GrowthPassportEntry entry) {
    final visual = entry.illustrationEmoji.isNotEmpty ? entry.illustrationEmoji : entry.stampEmoji;
    return InkWell(
      key: Key('passport_entry_${entry.id}'),
      borderRadius: BorderRadius.circular(20),
      onTap: () => _showDetails(entry),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: context.palette.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: entry.category.accentColor.withValues(alpha: .22)), boxShadow: const [BoxShadow(color: Color(0x0C273449), blurRadius: 10, offset: Offset(0, 3))]),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 54, height: 54, alignment: Alignment.center, decoration: BoxDecoration(color: entry.category.pastelColor, shape: BoxShape.circle), child: Text(visual, style: const TextStyle(fontSize: 27))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(entry.title, style: AppTextStyles.cardTitle(fontSize: 16, fontWeight: FontWeight.w800))),
              if (_repo.isEducatorView && !entry.isParentVisible)  Icon(Icons.lock_outline_rounded, size: 16, color: context.palette.textMuted),
            ]),
            const SizedBox(height: 3),
            Text(DateFormat('MMM d, yyyy').format(entry.date), style: AppTextStyles.caption(color: context.palette.textMuted, fontSize: 11)),
            const SizedBox(height: 7),
            Text(entry.description.isNotEmpty ? entry.description : entry.quoteOrMilestone, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.body(fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 5, children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: entry.category.pastelColor, borderRadius: BorderRadius.circular(8)), child: Text(entry.category.displayName, style: AppTextStyles.caption(color: entry.category.accentColor, fontSize: 10, fontWeight: FontWeight.w700))),
              Text('By ${entry.teacherName}', style: AppTextStyles.caption(fontSize: 11)),
            ]),
          ])),
        ]),
      ),
    );
  }

  Widget _emptyState(String name) => Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: context.palette.card, borderRadius: BorderRadius.circular(18)), child: Center(child: Text('No memories match this view for $name.', style: AppTextStyles.body(color: context.palette.textSecondary))));

  Widget _buildStickers(List<GrowthPassportEntry> entries) {
    final stickers = [
      ('Creative Explorer', '🎨', DevelopmentCategoryType.creativityAndImagination),
      ('Little Storyteller', '📖', DevelopmentCategoryType.communicationAndLanguage),
      ('Nature Discoverer', '🌿', DevelopmentCategoryType.cognitiveExploration),
      ('Helpful Friend', '🤝', DevelopmentCategoryType.socialInteraction),
      ('Curious Thinker', '💡', DevelopmentCategoryType.earlyLiteracyAndNumeracy),
      ('Music Explorer', '🎵', DevelopmentCategoryType.creativityAndImagination),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Celebration stickers', style: AppTextStyles.sectionHeading(fontSize: 20)),
        const SizedBox(height: 4),
        Text('A sticker marks a documented experience to remember.', style: AppTextStyles.caption()),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: stickers.map((sticker) {
              final earned = entries.any((entry) => entry.category == sticker.$3);
              return Opacity(
                opacity: earned ? 1 : .42,
                child: Container(
                  width: 105,
                  margin: const EdgeInsets.only(right: 9),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: earned ? sticker.$3.accentColor.withValues(alpha: .3) : context.palette.border,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(sticker.$2, style: const TextStyle(fontSize: 26)),
                      const SizedBox(height: 4),
                      Text(
                        sticker.$1,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: sticker.$3.accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildGallery() {
    final memories = [('🎨', 'Art studio', context.palette.peachTint), ('🌱', 'Nature walk', context.palette.mintTint), ('🧱', 'Project play', context.palette.skyTint)];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Digital memory gallery', style: AppTextStyles.sectionHeading(fontSize: 20)),
      const SizedBox(height: 4),
      Text('Illustrations from classroom projects and nursery memories', style: AppTextStyles.caption()),
      const SizedBox(height: 10),
      Row(children: memories.map((item) => Expanded(child: Container(height: 105, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: item.$3, borderRadius: BorderRadius.circular(16)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(item.$1, style: const TextStyle(fontSize: 35)), Text(item.$2, style: AppTextStyles.caption(fontWeight: FontWeight.w700))])))).toList()),
    ]);
  }

  void _showDetails(GrowthPassportEntry entry) {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => _detailSheet(entry));
  }

  Widget _detailSheet(GrowthPassportEntry entry) => Container(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), decoration: BoxDecoration(color: context.palette.card, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))), child: SafeArea(child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: context.palette.border, borderRadius: BorderRadius.circular(3)))), const SizedBox(height: 20), Center(child: Text(entry.illustrationEmoji.isNotEmpty ? entry.illustrationEmoji : entry.stampEmoji, style: const TextStyle(fontSize: 62))), const SizedBox(height: 12), Text(entry.title, style: AppTextStyles.screenTitle(fontSize: 25)), Text('${DateFormat('MMMM d, yyyy').format(entry.date)}  •  ${entry.category.displayName}', style: AppTextStyles.caption(color: entry.category.accentColor, fontWeight: FontWeight.w700)), const SizedBox(height: 18), _detailBlock('The learning memory', entry.description.isNotEmpty ? entry.description : entry.quoteOrMilestone), _detailBlock('Teacher observation', entry.reflectionNote.isNotEmpty ? entry.reflectionNote : 'A joyful classroom experience recorded by ${entry.teacherName}.'), _detailBlock('Recorded by', '${entry.teacherName}  •  ${entry.classroom}'), if (_repo.isEducatorView) ...[const SizedBox(height: 8), Row(children: [Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.edit_rounded), label: const Text('Edit entry'), onPressed: () { Navigator.pop(context); _showEntryForm(existing: entry); })), const SizedBox(width: 8), Expanded(child: FilledButton.icon(icon: Icon(entry.isParentVisible ? Icons.lock_rounded : Icons.visibility_rounded), label: Text(entry.isParentVisible ? 'Make private' : 'Parent-visible'), onPressed: () { _repo.setPassportVisibility(entry.id, !entry.isParentVisible); Navigator.pop(context); }))])]]))));

  Widget _detailBlock(String title, String text) => Padding(padding: const EdgeInsets.only(bottom: 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: AppTextStyles.caption(color: context.palette.textMuted, fontWeight: FontWeight.w800)), const SizedBox(height: 4), Text(text, style: AppTextStyles.body())]));

  Future<void> _showEntryForm({GrowthPassportEntry? existing}) async {
    final title = TextEditingController(text: existing?.title);
    final description = TextEditingController(text: existing?.description ?? existing?.quoteOrMilestone);
    final teacherNotes = TextEditingController(text: existing?.teacherNotes);
    var date = existing?.date ?? DateTime.now();
    var category = existing?.category ?? DevelopmentCategoryType.creativityAndImagination;
    var emoji = existing?.illustrationEmoji.isNotEmpty == true ? existing!.illustrationEmoji : '🌟';
    final saved = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (sheetContext) => StatefulBuilder(builder: (context, setSheetState) => Padding(padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20), child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(existing == null ? 'Add passport entry' : 'Edit passport entry', style: AppTextStyles.sectionHeading()), const SizedBox(height: 14), TextField(controller: title, decoration: const InputDecoration(labelText: 'Entry title *')), TextField(controller: description, maxLines: 3, decoration: const InputDecoration(labelText: 'Learning memory *')), TextField(controller: teacherNotes, decoration: InputDecoration(labelText: 'Teacher notes'.tr())), const SizedBox(height: 10), DropdownButtonFormField<DevelopmentCategoryType>(value: category, decoration: InputDecoration(labelText: 'Learning category *'.tr()), items: DevelopmentCategoryType.values.map((item) => DropdownMenuItem(value: item, child: Text(item.displayName))).toList(), onChanged: (value) => setSheetState(() => category = value!)), ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.calendar_today_rounded), title: Text(DateFormat('MMMM d, yyyy').format(date)), trailing: TextButton(onPressed: () async { final picked = await showDatePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime.now(), initialDate: date); if (picked != null) setSheetState(() => date = picked); }, child: const Text('Change')),), Wrap(spacing: 8, children: ['🌟', '🎨', '📖', '🤝', '🌿', '🧱', '🎵'].map((value) => ChoiceChip(label: Text(value, style: const TextStyle(fontSize: 20)), selected: emoji == value, onSelected: (_) => setSheetState(() => emoji = value))).toList()), const SizedBox(height: 18), SizedBox(width: double.infinity, child: FilledButton.icon(icon: const Icon(Icons.save_rounded), label: const Text('Save privately'), onPressed: () { if (title.text.trim().isEmpty || description.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add a title and learning memory.'))); return; } final entry = GrowthPassportEntry(id: existing?.id ?? 'pass_local_${DateTime.now().microsecondsSinceEpoch}', childId: _repo.currentChild.id, date: date, title: title.text.trim(), quoteOrMilestone: description.text.trim(), description: description.text.trim(), category: category, teacherName: _repo.currentChild.teacherName, classroom: _repo.currentChild.className, stampEmoji: emoji, illustrationEmoji: emoji, teacherNotes: teacherNotes.text.trim(), reflectionNote: teacherNotes.text.trim(), isParentVisible: existing?.isParentVisible ?? false, isDraft: false); final ok = existing == null ? _repo.addPassportEntry(entry) : _repo.updatePassportEntry(entry); if (ok) Navigator.pop(sheetContext, true); })), const SizedBox(height: 4), Center(child: Text('New entries stay private until a teacher shares them.', style: AppTextStyles.caption()))])))));
    title.dispose(); description.dispose(); teacherNotes.dispose();
    if (saved == true && mounted) setState(() {});
  }
}
