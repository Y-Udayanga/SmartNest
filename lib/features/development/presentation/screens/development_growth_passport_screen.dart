import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../data/models/development_models.dart';
import '../../data/repositories/development_repository.dart';

/// Growth Passport Screen: A charming keepsake record of memorable milestones,
/// teacher affirmations, and celebratory stamps marking the child's learning journey.
class DevelopmentGrowthPassportScreen extends StatefulWidget {
  const DevelopmentGrowthPassportScreen({super.key});

  @override
  State<DevelopmentGrowthPassportScreen> createState() =>
      _DevelopmentGrowthPassportScreenState();
}

class _DevelopmentGrowthPassportScreenState
    extends State<DevelopmentGrowthPassportScreen> {
  final _repo = DevelopmentRepository.instance;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onRepoChanged);
  }

  @override
  void dispose() {
    _repo.removeListener(_onRepoChanged);
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final child = _repo.currentChild;
    final entries = _repo.getPassportEntries(child.id);

    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F5),
      appBar: AppBar(
        title: Text(
          'Growth Passport',
          style: AppTextStyles.h3(fontSize: 18, color: AppColors.primaryText),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primaryText, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Passport Cover / ID Badge
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF2B3A4F), // Deep navy passport tone
                  Color(0xFF384C66),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x20273449),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text('📘', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 8),
                        Text(
                          'SMARTNEST PRESCHOOL',
                          style: AppTextStyles.caption(
                            color: const Color(0xFFFFD59E),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'OFFICIAL PASSPORT',
                        style: AppTextStyles.caption(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 9.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFFD59E), width: 1.5),
                      ),
                      child: ChildAvatar(avatarUrl: child.avatarEmoji, radius: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            child.name,
                            style: AppTextStyles.h2(
                              fontSize: 18,
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Class: ${child.className} • Age: ${child.age} Years',
                            style: AppTextStyles.caption(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                          Text(
                            'Lead Teacher: ${child.teacherName}',
                            style: AppTextStyles.caption(
                              color: const Color(0xFFFFD59E),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Section Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Commemorative Stamps (${entries.length})',
                style: AppTextStyles.h3(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              Text(
                'Keepsake Milestones',
                style: AppTextStyles.caption(color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Stamp entries
          if (entries.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Center(
                child: Text(
                  'No milestone stamps collected yet for ${child.name}.',
                  style: AppTextStyles.caption(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...entries.map((entry) => _buildPassportStampCard(entry)),
        ],
      ),
    );
  }

  Widget _buildPassportStampCard(GrowthPassportEntry entry) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: entry.badgeColor.withValues(alpha: 0.4),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: entry.badgeColor.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Stamp emblem & Title
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: entry.badgeColor.withValues(alpha: 0.12),
                  border: Border.all(
                    color: entry.badgeColor.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    entry.stampEmoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: AppTextStyles.cardTitle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('MMMM d, yyyy').format(entry.date),
                      style: AppTextStyles.caption(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: entry.category.pastelColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  entry.category.displayName,
                  style: AppTextStyles.caption(
                    color: entry.category.accentColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Quote / Milestone Note
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.backgroundCream,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder.withValues(alpha: 0.7)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.format_quote_rounded, size: 18, color: AppColors.peachDark),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    entry.quoteOrMilestone,
                    style: AppTextStyles.body(
                      color: AppColors.primaryText,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Reflection
          if (entry.reflectionNote.isNotEmpty) ...[
            Text(
              'Educator Reflection: ${entry.reflectionNote}',
              style: AppTextStyles.caption(
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 6),
          ],

          // Footer: Teacher signature
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Icon(Icons.edit_note_rounded, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                'Signed by ${entry.teacherName}',
                style: AppTextStyles.caption(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
