import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/mock/mock_parent_data.dart';
import '../../../../data/models/attendance_model.dart';

class ChildAttendanceHistoryScreen extends StatelessWidget {
  final bool showAppBarBackButton;

  const ChildAttendanceHistoryScreen({
    super.key,
    this.showAppBarBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final repo = MockParentRepository.instance;
    final child = repo.currentChild;
    final history = repo.attendanceHistory.where((a) => a.childId == child.id).toList();
    final rate = repo.attendanceRatePercentage.toStringAsFixed(0);

    return Scaffold(
      appBar: AppBar(
        title: Text('Attendance History', style: AppTextStyles.cardTitle().copyWith(fontSize: 20)),
        centerTitle: true,
        leading: showAppBarBackButton
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Banner
              CustomCard(
                padding: const EdgeInsets.all(20),
                gradient: const LinearGradient(
                  colors: [AppColors.mintGreenLight, AppColors.skyBlueLight],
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
                      child: Center(
                        child: Text(
                          '$rate%',
                          style: AppTextStyles.cardTitle(color: AppColors.mintGreenDark).copyWith(fontSize: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Monthly Attendance', style: AppTextStyles.cardTitle()),
                          const SizedBox(height: 2),
                          Text(
                            'Excellent consistency for ${child.name}. All records verified.',
                            style: AppTextStyles.caption(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text('Recent Logs', style: AppTextStyles.sectionHeading()),
              const SizedBox(height: 12),

              ...history.map((record) {
                final dateFormatted = DateFormat('EEE, MMM d, yyyy').format(record.date);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CustomCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: record.status == AttendanceStatus.present
                                ? AppColors.mintGreenLight
                                : AppColors.peachLight,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            record.status == AttendanceStatus.present
                                ? Icons.check_circle_rounded
                                : Icons.schedule_rounded,
                            color: record.status == AttendanceStatus.present
                                ? AppColors.mintGreenDark
                                : AppColors.peachDark,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(dateFormatted, style: AppTextStyles.cardTitle().copyWith(fontSize: 15)),
                              const SizedBox(height: 4),
                              Text(
                                'Check-in: ${record.checkInTime ?? "N/A"}'
                                '${record.morningTemperatureCelsius != null ? " • ${record.morningTemperatureCelsius}°C" : ""}',
                                style: AppTextStyles.caption(),
                              ),
                              if (record.remarks != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  record.remarks!,
                                  style: AppTextStyles.caption(color: AppColors.textSecondary),
                                ),
                              ],
                            ],
                          ),
                        ),
                        StatusPill(
                          label: record.statusLabel,
                          backgroundColor: record.status == AttendanceStatus.present
                              ? AppColors.mintGreenLight
                              : AppColors.peachLight,
                          textColor: record.status == AttendanceStatus.present
                              ? AppColors.mintGreenDark
                              : AppColors.peachDark,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
