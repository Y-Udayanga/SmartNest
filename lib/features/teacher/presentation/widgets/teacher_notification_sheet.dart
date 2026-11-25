import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../communication/presentation/screens/chat_detail_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class TeacherNotificationSheet extends StatelessWidget {
  const TeacherNotificationSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const TeacherNotificationSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = MockTeacherRepository.instance;
    final notifications = repo.notifications;

    return Container(
      decoration:  BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.palette.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Classroom Notifications',
                    style: TeacherTextStyles.sectionHeading(fontSize: 18),
                  ),
                  const SizedBox(width: 8),
                  if (repo.unreadNotificationCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${repo.unreadNotificationCount} New',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              TextButton(
                onPressed: () {
                  repo.markNotificationsAsRead();
                  Navigator.pop(context);
                },
                child: Text(
                  'Mark all read',
                  style: TeacherTextStyles.caption(
                    color: AppColors.skyBlueDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: notifications.length,
              separatorBuilder: (context, index) =>  Divider(height: 1, color: context.palette.border),
              itemBuilder: (ctx, index) {
                final notif = notifications[index];
                return InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ChatDetailScreen(
                          conversationId: 'conv_amaya_nethmi',
                          forcedViewerRole: UserRole.teacher,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                    child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: notif.iconColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(notif.icon, color: notif.iconColor, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    notif.title,
                                    style: TeacherTextStyles.cardTitle(
                                      fontSize: 14,
                                      fontWeight: notif.isRead ? FontWeight.w500 : FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  notif.time,
                                  style: TeacherTextStyles.caption(
                                    fontSize: 11,
                                    color: context.palette.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              notif.message,
                              style: TeacherTextStyles.bodyText(
                                fontSize: 13,
                                color: context.palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            ),
          ),
        ],
      ),
    );
  }
}
