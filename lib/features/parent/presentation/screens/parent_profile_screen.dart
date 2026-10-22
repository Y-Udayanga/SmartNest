import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../widgets/child_switcher_sheet.dart';
import '../../../teacher/presentation/screens/teacher_main_scaffold.dart';

class ParentProfileScreen extends StatefulWidget {
  const ParentProfileScreen({super.key});

  @override
  State<ParentProfileScreen> createState() => _ParentProfileScreenState();
}

class _ParentProfileScreenState extends State<ParentProfileScreen> {
  String _selectedLanguage = 'English';
  bool _pushNotifications = true;
  bool _activityAlerts = true;

  @override
  Widget build(BuildContext context) {
    final repo = MockParentRepository.instance;
    final currentChild = repo.currentChild;

    return Scaffold(
      appBar: AppBar(
        title: Text('Parent Profile & Settings', style: AppTextStyles.cardTitle().copyWith(fontSize: 20)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Parent Card
              CustomCard(
                padding: const EdgeInsets.all(20),
                gradient: const LinearGradient(
                  colors: [AppColors.skyBlueLight, AppColors.peachLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text('👨‍👩‍👧', style: TextStyle(fontSize: 28)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Mr. & Mrs. Perera', style: AppTextStyles.cardTitle().copyWith(fontSize: 18)),
                          const SizedBox(height: 2),
                          Text('perera.family@smartnest.lk', style: AppTextStyles.caption()),
                          const SizedBox(height: 4),
                          Text('+94 77 123 4567 • Primary Guardian', style: AppTextStyles.caption()),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Active Child Profile', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              CustomCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text(currentChild.avatarEmoji, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(currentChild.name, style: AppTextStyles.cardTitle(fontSize: 16)),
                          Text('${currentChild.className} • ${currentChild.nurseryName}', style: AppTextStyles.caption()),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        ChildSwitcherSheet.show(
                          context,
                          selectedChildId: currentChild.id,
                          onSelect: (newId) {
                            setState(() {
                              repo.selectChild(newId);
                            });
                          },
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.skyBlueDark),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                      child: Text('Switch', style: AppTextStyles.dashboardLabel(color: AppColors.skyBlueDark, fontSize: 12)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Language & Localization', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              CustomCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Column(
                  children: [
                    _buildLanguageTile('English', 'Default'),
                    const Divider(height: 1, color: AppColors.cardBorder),
                    _buildLanguageTile('සිංහල (Sinhala)', 'Noto Sans Sinhala'),
                    const Divider(height: 1, color: AppColors.cardBorder),
                    _buildLanguageTile('தமிழ் (Tamil)', 'Noto Sans Tamil'),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Preferences', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              CustomCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: AppColors.primarySkyBlue,
                      activeThumbColor: AppColors.skyBlueDark,
                      title: Text('Push Notifications', style: AppTextStyles.body(color: AppColors.primaryText)),
                      subtitle: Text('Instant updates on check-ins and meal logs', style: AppTextStyles.caption()),
                      value: _pushNotifications,
                      onChanged: (val) => setState(() => _pushNotifications = val),
                    ),
                    const Divider(height: 1, color: AppColors.cardBorder),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: AppColors.primarySkyBlue,
                      activeThumbColor: AppColors.skyBlueDark,
                      title: Text('AI Learning Recommendations', style: AppTextStyles.body(color: AppColors.primaryText)),
                      subtitle: Text('Receive simulated tailored home activity suggestions', style: AppTextStyles.caption()),
                      value: _activityAlerts,
                      onChanged: (val) => setState(() => _activityAlerts = val),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Role Switcher (Demo)', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              CustomCard(
                padding: const EdgeInsets.all(14),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.skyBlueLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('👩‍🏫', style: TextStyle(fontSize: 22)),
                  ),
                  title: Text('Switch to Teacher Portal', style: AppTextStyles.cardTitle(fontSize: 15)),
                  subtitle: Text('Manage Little Explorers classroom as Ms. Nethmi', style: AppTextStyles.caption()),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.skyBlueDark),
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const TeacherMainScaffold()),
                    );
                  },
                ),
              ),

              const SizedBox(height: 24),
              Center(
                child: Text(
                  'SmartNest Preschool App • v1.0.0 (AI Powered)',
                  style: AppTextStyles.caption(color: AppColors.textMuted),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageTile(String title, String subtitle) {
    final isSelected = _selectedLanguage == title;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedLanguage = title;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryText,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Text(
              'Language set to $title',
              style: AppTextStyles.caption(color: Colors.white),
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.dashboardLabel(fontSize: 14)),
                  Text(subtitle, style: AppTextStyles.caption()),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle_rounded, color: AppColors.skyBlueDark, size: 20)
            else
              const Icon(Icons.radio_button_unchecked_rounded, color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}
