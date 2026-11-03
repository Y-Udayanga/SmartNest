import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/admin_repository.dart';
import '../widgets/admin_section_header.dart';
import '../widgets/report_metric_card.dart';

class AdminReportsScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const AdminReportsScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen>
    with SingleTickerProviderStateMixin {
  final repo = AdminRepository.instance;
  late TabController _tabController;
  String _selectedPeriod = 'November 2026 (Current Term)';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    repo.addListener(_onRepoChanged);
  }

  @override
  void dispose() {
    _tabController.dispose();
    repo.removeListener(_onRepoChanged);
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: SafeArea(
        child: Column(
          children: [
            // Period Selector & Export Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F8FA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedPeriod,
                          isExpanded: true,
                          style: AdminTextStyles.bodyMedium(fontSize: 13),
                          items: const [
                            DropdownMenuItem(
                              value: 'November 2026 (Current Term)',
                              child: Text('November 2026 (Current Term)'),
                            ),
                            DropdownMenuItem(
                              value: 'October 2026 (Term 4)',
                              child: Text('October 2026 (Term 4)'),
                            ),
                            DropdownMenuItem(
                              value: 'September 2026 (Term 3)',
                              child: Text('September 2026 (Term 3)'),
                            ),
                            DropdownMenuItem(
                              value: 'Academic Year 2026 Annual',
                              child: Text('Academic Year 2026 Annual'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedPeriod = val);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  PopupMenuButton<String>(
                    icon: Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.skyBlueLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.file_download_outlined, color: AppColors.skyBlueDark, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            'Export',
                            style: AdminTextStyles.button(color: AppColors.skyBlueDark, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    onSelected: (val) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('$val exported successfully for $_selectedPeriod.'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    },
                    itemBuilder: (ctx) => const [
                      PopupMenuItem(value: 'PDF Summary Report', child: Text('Export PDF Report')),
                      PopupMenuItem(value: 'CSV Spreadsheet Data', child: Text('Download CSV Table')),
                    ],
                  ),
                ],
              ),
            ),

            // Tab Bar
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: AppColors.skyBlueDark,
                indicatorWeight: 3,
                labelColor: AppColors.skyBlueDark,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: AdminTextStyles.caption(fontWeight: FontWeight.w700, fontSize: 12.5),
                unselectedLabelStyle: AdminTextStyles.caption(fontWeight: FontWeight.w500, fontSize: 12.5),
                tabs: const [
                  Tab(text: 'Enrollment'),
                  Tab(text: 'Staff & Ratios'),
                  Tab(text: 'Finance'),
                  Tab(text: 'AI Summary & Localized'),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.cardBorder),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildEnrollmentTab(),
                  _buildStaffingTab(),
                  _buildFinanceTab(),
                  _buildAiAndLocalizedTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- TAB 1: ENROLLMENT & DEMOGRAPHICS ---
  Widget _buildEnrollmentTab() {
    final girls = repo.students.where((s) => s.gender.toLowerCase() == 'girl').length;
    final boys = repo.students.where((s) => s.gender.toLowerCase() == 'boy').length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ReportMetricCard(
                  title: 'Total Enrolled',
                  value: '${repo.totalEnrolledInClassrooms}',
                  comparisonText: '+8% vs. prior term',
                  isPositive: true,
                  icon: Icons.groups_rounded,
                  accentColor: AppColors.skyBlueDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ReportMetricCard(
                  title: 'Occupancy Rate',
                  value: '${repo.overallOccupancyPercentage.toStringAsFixed(1)}%',
                  comparisonText: '${repo.totalCapacity - repo.totalEnrolledInClassrooms} available seats',
                  progress: repo.overallOccupancyPercentage / 100,
                  icon: Icons.pie_chart_outline_rounded,
                  accentColor: AppColors.yellowDark,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Classroom Occupancy Breakdown Bar Chart
          AdminSectionHeader(
            title: 'Classroom Seat Utilization',
            subtitle: 'Enrolled students vs. licensed capacity limits',
          ),
          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: repo.classrooms.map((cls) {
                final count = repo.getStudentCountInClassroom(cls.id);
                final ratio = cls.capacity > 0 ? (count / cls.capacity).clamp(0.0, 1.0) : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Text(cls.emoji, style: const TextStyle(fontSize: 18)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    cls.name,
                                    style: AdminTextStyles.cardTitle(fontSize: 14),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$count / ${cls.capacity} (${(ratio * 100).toInt()}%)',
                            style: AdminTextStyles.bodyMedium(fontSize: 12.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ratio,
                          backgroundColor: const Color(0xFFF0F3F7),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            ratio >= 0.95
                                ? AppColors.error
                                : ratio >= 0.8
                                    ? AppColors.yellowDark
                                    : AppColors.mintGreenDark,
                          ),
                          minHeight: 8,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 20),

          // Gender & Age Group Distribution
          AdminSectionHeader(
            title: 'Student Demographics & Diversity',
            subtitle: 'Gender and age group categorization',
          ),
          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildDemographicPill('👧 Girls', '$girls', AppColors.peachLight, AppColors.peachDark),
                    _buildDemographicPill('👦 Boys', '$boys', AppColors.skyBlueLight, AppColors.skyBlueDark),
                    _buildDemographicPill('🧒 Needs', '2', AppColors.lavenderLight, AppColors.lavenderDark),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(color: AppColors.cardBorder),
                const SizedBox(height: 8),
                _buildMetricRow('Toddlers (18 - 36 Mo)', '8 Students'),
                _buildMetricRow('Preschoolers (3 - 4 Yrs)', '12 Students'),
                _buildMetricRow('Pre-Kindergarten (4 - 5 Yrs)', '4 Students'),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // --- TAB 2: STAFFING & RATIOS ---
  Widget _buildStaffingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ReportMetricCard(
                  title: 'Care Ratio',
                  value: repo.staffToChildRatio,
                  comparisonText: 'Regulation target <= 1:8',
                  isPositive: true,
                  icon: Icons.verified_user_outlined,
                  accentColor: AppColors.mintGreenDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ReportMetricCard(
                  title: 'Attendance Avg',
                  value: '${repo.averageDailyAttendancePercentage}%',
                  comparisonText: 'Consistent week over week',
                  isPositive: true,
                  progress: 0.946,
                  icon: Icons.event_available_rounded,
                  accentColor: AppColors.skyBlueDark,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          AdminSectionHeader(
            title: 'Staff Roles & Allocations',
            subtitle: 'Certified early childhood educators and specialists',
          ),
          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                _buildMetricRow('Lead Classroom Teachers', '${repo.leadTeachersCount} Members'),
                _buildMetricRow('Assistant Early Years Educators', '1 Member'),
                _buildMetricRow('Pediatric Healthcare / Nurses', '1 Member'),
                _buildMetricRow('Center Management & Directors', '1 Member'),
                _buildMetricRow('Staff on Scheduled Leave', '0 Members'),
              ],
            ),
          ),

          const SizedBox(height: 20),

          AdminSectionHeader(
            title: 'Safety, Health & Compliance Audits',
            subtitle: 'Regulatory safety and medical records checks',
          ),
          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                _buildComplianceRow('Pediatric First Aid Certification', '100% Certified', true),
                _buildComplianceRow('Allergy & Dietary Action Plans', '100% Documented', true),
                _buildComplianceRow('Emergency Evacuation Drill Log', 'Completed Oct 18, 2026', true),
                _buildComplianceRow('National Childcare License LK-ECC', 'Valid until Dec 2027', true),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // --- TAB 3: FINANCE & COLLECTIONS ---
  Widget _buildFinanceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ReportMetricCard(
                  title: 'Total Invoiced',
                  value: 'Rs. ${(repo.totalBilledAmount / 1000).toStringAsFixed(0)}k',
                  comparisonText: '${repo.fees.length} Total Invoices',
                  isPositive: true,
                  icon: Icons.receipt_long_rounded,
                  accentColor: AppColors.skyBlueDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ReportMetricCard(
                  title: 'Collection Rate',
                  value: '${repo.collectionRatePercentage.toStringAsFixed(1)}%',
                  comparisonText: 'Target: >= 90%',
                  isPositive: repo.collectionRatePercentage >= 90,
                  progress: repo.collectionRatePercentage / 100,
                  icon: Icons.payments_rounded,
                  accentColor: AppColors.mintGreenDark,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          AdminSectionHeader(
            title: 'Fee Ledger Breakdown',
            subtitle: 'Categorized collections and revenue sources',
          ),
          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                for (final type in AdminFeeType.values)
                  _buildMetricRow(type.label, 'LKR ${repo.fees.where((f) => f.feeType == type).fold(0.0, (sum, f) => sum + f.paidAmount).toStringAsFixed(2)}'),
                const Divider(color: AppColors.cardBorder),
                _buildMetricRow('Total Collected to Date', 'Rs. ${repo.totalCollectedAmount.toStringAsFixed(0)}'),
                _buildMetricRow('Total Outstanding Pending', 'Rs. ${repo.totalOutstandingAmount.toStringAsFixed(0)}'),
                _buildMetricRow('Overdue Invoice Balance', 'LKR ${repo.totalOverdueAmount.toStringAsFixed(2)} (${repo.overdueInvoicesCount} invoices)'),
              ],
            ),
          ),

          const SizedBox(height: 20),

          AdminSectionHeader(
            title: 'Payment Channel Distribution',
            subtitle: 'Method of settlement utilized by parents',
          ),
          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                for (final method in {...AdminRepository.paymentMethods, ...repo.fees.expand((f) => f.transactions.map((t) => t.paymentMethod))})
                  _buildProgressMetric(method,
                    repo.totalCollectedAmount == 0 ? 0 : repo.fees.expand((f) => f.transactions).where((t) => t.paymentMethod == method).fold(0.0, (sum, t) => sum + t.amount) / repo.totalCollectedAmount,
                    'LKR ${repo.fees.expand((f) => f.transactions).where((t) => t.paymentMethod == method).fold(0.0, (sum, t) => sum + t.amount).toStringAsFixed(2)}'),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // --- TAB 4: AI EXECUTIVE SUMMARY & LOCALIZATION ---
  Widget _buildAiAndLocalizedTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Simulated AI Insights Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F8FF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFDDE3FF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: AppColors.lavenderDark, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'AI Nursery Executive Forecast',
                      style: AdminTextStyles.welcomeHeading(fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Simulated administrative projection based on current term occupancy (${repo.overallOccupancyPercentage.toStringAsFixed(0)}%), ${repo.staffToChildRatio} teacher ratio, and ${repo.collectionRatePercentage.toStringAsFixed(0)}% fee collection.',
                  style: AdminTextStyles.body(color: AppColors.textSecondary, fontSize: 13.5),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '1. Academic Year 2027 Enrollment Forecast:',
                        style: AdminTextStyles.cardTitle(fontSize: 13.5),
                      ),
                      Text(
                        'High demand in Little Explorers suggests opening 1 additional afternoon cohort or increasing capacity from 25 to 28 with an assistant teacher.',
                        style: AdminTextStyles.caption(fontSize: 12.5),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '2. Budget & Supply Recommendation:',
                        style: AdminTextStyles.cardTitle(fontSize: 13.5),
                      ),
                      Text(
                        'Reorder sensory play materials, organic fruit snack packs, and phonics workbooks by November 15 to take advantage of educational bundle discounts.',
                        style: AdminTextStyles.caption(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Localized Administrative Information (Sinhala & Tamil)
          AdminSectionHeader(
            title: 'Localized Administrative Notices',
            subtitle: 'Official bilingual notice documentation for parent communications',
          ),
          const SizedBox(height: 8),

          // Sinhala Notice Card
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.yellowLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'සිංහල (Sinhala Official Notice)',
                        style: AdminTextStyles.badge(color: AppColors.yellowDark, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'වාර්ෂික ලියාපදිංචි වාර්තාව සහ මාසික ගාස්තු සාරාංශය',
                  style: AdminTextStyles.sinhala(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'ස්මාර්ට්නෙස්ට් පෙරපාසල: 2026 වාරය සඳහා ළමුන්ගේ පැමිණීම, පන්ති කාමර ධාරිතාවය සහ අධ්‍යාපනික වැඩසටහන් සාර්ථකව ක්‍රියාත්මක වේ. වැඩිදුර තොරතුරු සඳහා ප්‍රධාන කාර්යාලය අමතන්න.',
                  style: AdminTextStyles.sinhala(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Tamil Notice Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.mintGreenLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'தமிழ் (Tamil Official Notice)',
                        style: AdminTextStyles.badge(color: AppColors.mintGreenDark, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'வருடாந்திர பதிவு அறிக்கை மற்றும் மாதாந்திர கட்டண சுருக்கம்',
                  style: AdminTextStyles.tamil(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'ஸ்மார்ட்நெஸ்ட் பாலர் பள்ளி: 2026 ஆம் கல்வியாண்டிற்கான மாணவர் சேர்க்கை மற்றும் வகுப்பறை மேலாண்மை முழுமையாக சீரமைக்கப்பட்டுள்ளது. கட்டண விவரங்கள் மற்றும் பதிவுகளுக்கு பிரதான அலுவலகத்தை தொடர்பு கொள்ளவும்.',
                  style: AdminTextStyles.tamil(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildDemographicPill(String label, String value, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(label, style: AdminTextStyles.caption(color: fg, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: AdminTextStyles.kpiValue(fontSize: 18, color: fg)),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: AdminTextStyles.caption(fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(value, style: AdminTextStyles.bodyMedium(fontSize: 13.5)),
        ],
      ),
    );
  }

  Widget _buildComplianceRow(String title, String status, bool pass) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(title, style: AdminTextStyles.caption(fontSize: 13))),
          Row(
            children: [
              Icon(
                pass ? Icons.check_circle_rounded : Icons.warning_rounded,
                size: 16,
                color: pass ? AppColors.mintGreenDark : AppColors.error,
              ),
              const SizedBox(width: 6),
              Text(
                status,
                style: AdminTextStyles.bodyMedium(
                  fontSize: 12.5,
                  color: pass ? AppColors.mintGreenDark : AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressMetric(String label, double ratio, String percentLabel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AdminTextStyles.caption(fontSize: 12.5)),
            Text(percentLabel, style: AdminTextStyles.bodyMedium(fontSize: 12.5)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            backgroundColor: const Color(0xFFF0F3F7),
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.skyBlueDark),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}
