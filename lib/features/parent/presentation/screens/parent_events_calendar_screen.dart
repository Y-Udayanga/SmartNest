import 'package:flutter/material.dart';

import '../../../../core/widgets/parent_page_scroll_view.dart';

import 'package:intl/intl.dart';

import '../../data/parent_module_environment.dart';
import '../session/parent_live_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/child_avatar.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../data/calendar/firestore_parent_calendar_gateway.dart';
import '../../data/calendar/parent_calendar_codec.dart';
import '../../data/calendar/parent_calendar_controller.dart';
import '../../data/calendar/parent_calendar_snapshot.dart';
import '../../data/repositories/firebase_parent_repository.dart';
import '../../data/sources/firebase_parent_auth_session.dart';
import '../session/parent_child_scope.dart';
import '../session/parent_child_selection.dart';
import '../session/parent_child_view_sync.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/event_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';
import '../../../../core/widgets/dashboard_footer.dart';
import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models/user_role.dart';

import '../../../../core/localization/app_strings.dart';
class ParentEventsCalendarScreen extends StatefulWidget {
  final bool showAppBarBackButton;
  final ParentCalendarController? calendar;

  const ParentEventsCalendarScreen({
    super.key,
    this.showAppBarBackButton = false,
    this.calendar,
  });

  @override
  State<ParentEventsCalendarScreen> createState() =>
      _ParentEventsCalendarScreenState();
}

class _ParentEventsCalendarScreenState extends State<ParentEventsCalendarScreen>
    with SingleTickerProviderStateMixin, ParentChildViewSync {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  String _selectedCategory = 'All';
  bool _isCalendarView = true;

  // Local state for RSVPs and Reminder preferences during the mock session.
  // A live calendar keeps RSVP on events/{eventId}/rsvps/{uid}.
  final Map<String, String?> _rsvpState = {};
  final Map<String, String> _reminderState = {};
  ParentCalendarController? _ownedCalendar;

  ParentCalendarController? get _calendar => widget.calendar ?? _ownedCalendar;

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  final List<String> _categories = [
    'All',
    'Upcoming',
    'Meetings',
    'Celebrations',
    'Holidays',
    'Educational',
    'School Events',
  ];

  @override
  void initState() {
    super.initState();
    final now = parentColomboWallClock(DateTime.now());
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
    _animController.forward();

    if (widget.calendar != null) return;
    final demoEvents = ParentModuleEnvironment.instance.demoCatalog;
    if (demoEvents == null) return;
    for (final event in demoEvents.upcomingEvents) {
      if (event.parentRsvpStatus != null) {
        _rsvpState[event.id] = event.parentRsvpStatus;
      }
      _reminderState[event.id] = event.reminderPreference;
    }
  }

  @override
  void dispose() {
    _ownedCalendar?.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindCalendar();
  }

  @override
  void onParentChildChanged() {
    _bindCalendar();
    super.onParentChildChanged();
  }

  void _bindCalendar() {
    if (!mounted) return;
    final subject =
        ParentChildScope.readOf(context)?.dashboardSubject ??
        ParentChildSessionBinding.attached?.dashboardSubject;
    final injected = widget.calendar;
    if (injected != null) {
      injected.watch(subject, _focusedMonth.year, _focusedMonth.month);
      return;
    }
    if (!ParentModuleEnvironment.instance.attachFirestore) return;
    final repository =
        ParentChildScope.readOf(context) ?? ParentChildSessionBinding.attached;
    if (repository is! FirebaseParentRepository) return;
    _ownedCalendar ??= ParentCalendarController(
      gateway: FirestoreParentCalendarGateway(),
      authSession: FirebaseParentAuthSession(),
    );
    _ownedCalendar!.watch(
      repository.dashboardSubject,
      _focusedMonth.year,
      _focusedMonth.month,
    );
  }

  void _onCategorySelected(String category) {
    if (_selectedCategory == category) return;
    setState(() {
      _selectedCategory = category;
    });
    _animController.reset();
    _animController.forward();
  }

  void _onViewModeToggled(bool isCalendar) {
    if (_isCalendarView == isCalendar) return;
    setState(() {
      _isCalendarView = isCalendar;
    });
    _animController.reset();
    _animController.forward();
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1);
    final lastDay = DateTime(next.year, next.month + 1, 0).day;
    final day = _selectedDate.day.clamp(1, lastDay);
    setState(() {
      _focusedMonth = next;
      _selectedDate = DateTime(next.year, next.month, day);
    });
    _bindCalendar();
  }

  void _goToPreviousMonth() => _shiftMonth(-1);

  void _goToNextMonth() => _shiftMonth(1);

  void _goToToday() {
    final now = parentColomboWallClock(DateTime.now());
    setState(() {
      _focusedMonth = DateTime(now.year, now.month, 1);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
    _bindCalendar();
  }

  void _openChildSwitcher(BuildContext context) {
    ParentChildSelection.openSwitcher(
      context,
      onChanged: () => setState(() {}),
    );
  }

  Future<void> _updateRsvp(
    String eventId,
    String newStatus,
    String eventTitle,
  ) async {
    final live = _calendar;
    if (live != null) {
      final saved = await live.submitRsvp(eventId, newStatus);
      if (!mounted) return;
      if (saved == null) {
        setState(() {});
        final notice = live.notice ?? parentCalendarOfflineMessage;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(notice)),
        );
        return;
      }
      setState(() {
        _rsvpState[eventId] = newStatus;
      });
      _showRsvpSnack(newStatus, eventTitle, savedLocally: false);
      return;
    }

    setState(() {
      _rsvpState[eventId] = newStatus;
    });
    _showRsvpSnack(newStatus, eventTitle, savedLocally: true);
  }

  void _showRsvpSnack(
    String newStatus,
    String eventTitle, {
    required bool savedLocally,
  }) {
    final suffix = savedLocally ? ' (Local session state).' : '.';
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: newStatus == 'Going'
            ? SmartNestPalette.active.accentFor(const Color(0xFF2E7D32))
            : newStatus == 'Maybe'
            ? SmartNestPalette.active.accentFor(const Color(0xFFE65100))
            : context.palette.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            Icon(
              newStatus == 'Going'
                  ? Icons.check_circle_rounded
                  : newStatus == 'Maybe'
                  ? Icons.help_outline_rounded
                  : Icons.cancel_outlined,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'RSVP for "$eventTitle" updated to "$newStatus"$suffix',
                style: AppTextStyles.body(fontSize: 13, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _updateReminder(String eventId, String preference, String eventTitle) {
    setState(() {
      _reminderState[eventId] = preference;
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: context.palette.isDark
            ? context.palette.skyTint
            : context.palette.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            const Icon(
              Icons.notifications_active_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                preference == 'None'
                    ? 'Reminder removed for "$eventTitle".'
                    : 'Mock reminder preference set to "$preference" for "$eventTitle".',
                style: AppTextStyles.body(fontSize: 13, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Celebrations':
        return AppColors.lavenderDark;
      case 'Parent Meetings':
        return AppColors.skyBlueDark;
      case 'Holidays':
        return AppColors.peachDark;
      case 'Educational Programs':
        return AppColors.mintGreenDark;
      case 'School Events':
        return const Color(0xFFE65100);
      default:
        return AppColors.lavenderDark;
    }
  }

  Color _getCategoryBgColor(String category) {
    switch (category) {
      case 'Celebrations':
        return context.palette.lavenderTint;
      case 'Parent Meetings':
        return context.palette.skyTint;
      case 'Holidays':
        return context.palette.peachTint;
      case 'Educational Programs':
        return context.palette.mintTint;
      case 'School Events':
        return context.palette.yellowTint;
      default:
        return context.palette.lavenderTint;
    }
  }

  void _openEventDetailsModal(BuildContext context, PreschoolEvent event) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final currentRsvp = _rsvpState[event.id] ?? event.parentRsvpStatus;
            final currentReminder =
                _reminderState[event.id] ?? event.reminderPreference;

            return Container(
              height: MediaQuery.of(context).size.height * 0.90,
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  // Drag Handle
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: context.palette.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  // Header Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StatusPill(
                          label: event.category,
                          backgroundColor: _getCategoryBgColor(event.category),
                          textColor: _getCategoryColor(event.category),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.palette.textSecondary,
                          ),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                  ),

                  // Scrollable Details
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Event Banner & Title
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: _getCategoryBgColor(event.category),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: _getCategoryColor(event.category)
                                        .withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    event.illustrationEmoji,
                                    style: const TextStyle(fontSize: 30),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      event.title,
                                      style: AppTextStyles.cardTitle(
                                        fontSize: 18,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      DateFormat('EEEE, MMMM d, y')
                                          .format(event.dateTime),
                                      style: AppTextStyles.caption(
                                        color: _getCategoryColor(
                                          event.category,
                                        ),
                                      ).copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 18),

                          // Quick Info Grid Card
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: SmartNestPalette.active.surfaceFor(
                                const Color(0xFFFAFAFA),
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: context.palette.border),
                            ),
                            child: Column(
                              children: [
                                _buildDetailRow(
                                  Icons.access_time_rounded,
                                  'Time',
                                  event.timeString,
                                  AppColors.skyBlueDark,
                                ),
                                Divider(
                                  height: 16,
                                  color: context.palette.border,
                                ),
                                _buildDetailRow(
                                  Icons.location_on_outlined,
                                  'Location',
                                  '${event.location} • ${event.venueDetails}',
                                  AppColors.peachDark,
                                ),
                                Divider(
                                  height: 16,
                                  color: context.palette.border,
                                ),
                                _buildDetailRow(
                                  Icons.school_outlined,
                                  'Organizer',
                                  event.organizer,
                                  AppColors.mintGreenDark,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Full Description
                          Text(
                            'About this Event'.tr(),
                            style: AppTextStyles.cardTitle(fontSize: 15),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            event.description,
                            style: AppTextStyles.body(
                              color: context.palette.textPrimary,
                            ).copyWith(height: 1.45),
                          ),

                          const SizedBox(height: 18),

                          // Event Schedule Breakdown
                          if (event.schedule.isNotEmpty) ...[
                            Text(
                              'Program Schedule',
                              style: AppTextStyles.cardTitle(fontSize: 15),
                            ),
                            const SizedBox(height: 8),
                            ...event.schedule.map((item) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.radio_button_checked_rounded,
                                      size: 14,
                                      color: SmartNestPalette.active.accentFor(
                                        AppColors.lavenderDark,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        item,
                                        style: AppTextStyles.caption(
                                          color: context.palette.textPrimary,
                                        ).copyWith(fontSize: 12.5),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            const SizedBox(height: 16),
                          ],

                          // Materials & Dress Code
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: context.palette.yellowTint,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.softYellow),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.inventory_2_outlined,
                                      size: 16,
                                      color: SmartNestPalette.active.accentFor(
                                        AppColors.yellowDark,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Materials & Preparation',
                                      style: AppTextStyles.cardTitle(
                                        color: SmartNestPalette.active
                                            .accentFor(AppColors.yellowDark),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  event.materialsRequired,
                                  style: AppTextStyles.caption(
                                    color: context.palette.textPrimary,
                                  ).copyWith(fontSize: 12),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  '💡 Parent Guidance: ${event.parentInstructions}',
                                  style:
                                      AppTextStyles.caption(
                                        color: context.palette.textSecondary,
                                      ).copyWith(
                                        fontSize: 11.5,
                                        fontStyle: FontStyle.italic,
                                      ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          // 7. Event Reminder Preference Selector
                          Text(
                            'Event Reminder',
                            style: AppTextStyles.cardTitle(fontSize: 15),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Choose when you would like a mock calendar reminder prompt:',
                            style: AppTextStyles.caption(),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children:
                                [
                                  'None',
                                  '2 hours before',
                                  '1 day before',
                                  '2 days before',
                                ].map((rem) {
                                  final isSelected = currentReminder == rem;
                                  return ChoiceChip(
                                    label: Text(rem),
                                    selected: isSelected,
                                    onSelected: (val) {
                                      if (val) {
                                        _updateReminder(
                                          event.id,
                                          rem,
                                          event.title,
                                        );
                                        setModalState(() {});
                                      }
                                    },
                                    selectedColor: AppColors.skyBlueDark,
                                    labelStyle: AppTextStyles.dashboardLabel(
                                      fontSize: 12,
                                      color: isSelected
                                          ? Colors.white
                                          : context.palette.textPrimary,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                    backgroundColor: context.palette.card,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(
                                        color: isSelected
                                            ? AppColors.skyBlueDark
                                            : context.palette.border,
                                      ),
                                    ),
                                  );
                                }).toList(),
                          ),

                          const SizedBox(height: 20),

                          // 5. RSVP Simulation Control
                          if (event.requiresRsvp) ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: SmartNestPalette.active.surfaceFor(
                                  const Color(0xFFF0F4FF),
                                ),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: SmartNestPalette.active.surfaceFor(
                                    const Color(0xFFD0E1FD),
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'RSVP Response',
                                        style: AppTextStyles.cardTitle(
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (currentRsvp != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: context.palette.card,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            'Current: $currentRsvp',
                                            style: AppTextStyles.badge(
                                              color: SmartNestPalette.active
                                                  .accentFor(
                                                    AppColors.skyBlueDark,
                                                  ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Will your family attend this nursery event? Updates are stored locally for this mock demonstration.',
                                    style: AppTextStyles.caption(
                                      color: context.palette.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildRsvpButton(
                                          label: 'Going',
                                          icon: Icons.check_circle_rounded,
                                          isSelected: currentRsvp == 'Going',
                                          activeColor: SmartNestPalette.active
                                              .accentFor(
                                                const Color(0xFF2E7D32),
                                              ),
                                          activeBgColor: const Color(
                                            0xFFE8F5E9,
                                          ),
                                          onTap: () async {
                                            await _updateRsvp(
                                              event.id,
                                              'Going',
                                              event.title,
                                            );
                                            setModalState(() {});
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _buildRsvpButton(
                                          label: 'Maybe',
                                          icon: Icons.help_outline_rounded,
                                          isSelected: currentRsvp == 'Maybe',
                                          activeColor: SmartNestPalette.active
                                              .accentFor(
                                                const Color(0xFFE65100),
                                              ),
                                          activeBgColor: const Color(
                                            0xFFFFF3E0,
                                          ),
                                          onTap: () async {
                                            await _updateRsvp(
                                              event.id,
                                              'Maybe',
                                              event.title,
                                            );
                                            setModalState(() {});
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _buildRsvpButton(
                                          label: 'Not Going',
                                          icon: Icons.cancel_outlined,
                                          isSelected:
                                              currentRsvp == 'Not Going',
                                          activeColor: SmartNestPalette.active
                                              .accentFor(
                                                const Color(0xFFC62828),
                                              ),
                                          activeBgColor: const Color(
                                            0xFFFFEBEE,
                                          ),
                                          onTap: () async {
                                            await _updateRsvp(
                                              event.id,
                                              'Not Going',
                                              event.title,
                                            );
                                            setModalState(() {});
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Close Button
                  SafeArea(
                    top: false,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: context.palette.card,
                        border: Border(
                          top: BorderSide(color: context.palette.border),
                        ),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(modalCtx),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.palette.isDark
                                ? context.palette.skyTint
                                : context.palette.textPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'Done',
                            style: AppTextStyles.button(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openAnnouncementModal(BuildContext context, NurseryAnnouncement ann) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: context.palette.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StatusPill(
                    label: ann.category,
                    backgroundColor: ann.isUrgent
                        ? context.palette.peachTint
                        : context.palette.skyTint,
                    textColor: ann.isUrgent
                        ? AppColors.peachDark
                        : AppColors.skyBlueDark,
                  ),
                  Text(
                    DateFormat('MMM d, y').format(ann.date),
                    style: AppTextStyles.dataLabel(
                      color: context.palette.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(ann.iconEmoji, style: const TextStyle(fontSize: 26)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      ann.title,
                      style: AppTextStyles.cardTitle(fontSize: 17),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                ann.fullContent,
                style: AppTextStyles.body(color: context.palette.textPrimary)
                    .copyWith(height: 1.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: SmartNestPalette.active.surfaceFor(
                    const Color(0xFFFAFAFA),
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.palette.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: SmartNestPalette.active.accentFor(
                        AppColors.mintGreenDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Published by ${ann.author}',
                      style: AppTextStyles.caption(
                        color: context.palette.textSecondary,
                      ).copyWith(fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.palette.isDark
                          ? context.palette.skyTint
                          : context.palette.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Close',
                      style: AppTextStyles.button(fontSize: 14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value,
    Color iconColor,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: iconColor),
        const SizedBox(width: 10),
        SizedBox(
          width: 75,
          child: Text(
            label,
            style: AppTextStyles.dashboardLabel(
              color: context.palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTextStyles.dataLabel(
              color: context.palette.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRsvpButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required Color activeColor,
    required Color activeBgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? activeBgColor : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? activeColor : context.palette.border,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? activeColor : context.palette.textSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTextStyles.dashboardLabel(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : context.palette.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final calendar = _calendar;
    if (calendar == null) return _buildReady(context, null);
    return AnimatedBuilder(
      animation: calendar,
      builder: (context, _) {
        final snapshot = calendar.snapshot;
        if (snapshot.isLoading) {
          return Scaffold(
            backgroundColor: context.palette.background,
            body: AppLoadingIndicator(
              key: Key('parent_events_loading'),
              message: 'Loading events',
            ),
          );
        }
        if (snapshot.isPermissionDenied) {
          final demo = ParentModuleEnvironment.instance.demoCatalog;
          if (demo != null &&
              (demo.upcomingEvents.isNotEmpty ||
                  demo.nurseryAnnouncements.isNotEmpty)) {
            return _buildReady(context, null);
          }
          final l10n = AppLocalizations.of(context);
          return Scaffold(
            backgroundColor: context.palette.background,
            appBar: widget.showAppBarBackButton
                ? SmartNestDashboardAppBar(
                    role: UserRole.parent,
                    title: l10n?.eventsTitle ?? 'Events & Calendar',
                    showLogout: false,
                  )
                : null,
            body: AppErrorState(
              key: const Key('parent_events_denied'),
              title: 'Events unavailable',
              message: snapshot.message,
              onRetry: _bindCalendar,
            ),
          );
        }
        if (snapshot.isFailure) {
          final demo = ParentModuleEnvironment.instance.demoCatalog;
          if (demo != null &&
              (demo.upcomingEvents.isNotEmpty ||
                  demo.nurseryAnnouncements.isNotEmpty)) {
            return _buildReady(context, null);
          }
          final l10n = AppLocalizations.of(context);
          return Scaffold(
            backgroundColor: context.palette.background,
            appBar: widget.showAppBarBackButton
                ? SmartNestDashboardAppBar(
                    role: UserRole.parent,
                    title: l10n?.eventsTitle ?? 'Events & Calendar',
                    showLogout: false,
                  )
                : null,
            body: AppErrorState(
              key: const Key('parent_events_failure'),
              title: 'Events unavailable',
              message: snapshot.message,
              onRetry: _bindCalendar,
            ),
          );
        }
        return _buildReady(context, snapshot);
      },
    );
  }

  Widget _buildReady(BuildContext context, ParentCalendarSnapshot? live) {
    final demo = ParentModuleEnvironment.instance.demoCatalog;
    if (live == null && demo == null) {
      return const ParentLiveDisconnected(
        gateKey: 'parent_events_disconnected',
        title: 'Events are not connected',
      );
    }
    final child = ParentChildSelection.childOf(context);
    final allEvents = live == null ? demo!.upcomingEvents : live.events;
    final announcements = live == null
        ? demo!.nurseryAnnouncements
        : live.announcements;

    // Filter events for the view
    final displayedEvents = live == null
        ? demo!.getFilteredEvents(
            _selectedCategory,
            _isCalendarView ? _selectedDate : null,
            _isCalendarView,
          )
        : filterParentCalendarEvents(
            live.events,
            category: _selectedCategory,
            selectedDate: _isCalendarView ? _selectedDate : null,
            calendarView: _isCalendarView,
          );

    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: widget.showAppBarBackButton
          ? SmartNestDashboardAppBar(
              role: UserRole.parent,
              title: l10n?.eventsTitle ?? 'Events & Calendar',
              showLogout: false,
            )
          : null,
      bottomNavigationBar: widget.showAppBarBackButton
          ? const DashboardFooter()
          : null,
      body: SafeArea(
        child: ParentPageScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header with Illustrations
              _buildIllustratedHeader(context, child),

              if (_calendar?.notice != null) ...[
                const SizedBox(height: 12),
                Text(
                  _calendar!.notice!,
                  key: const Key('parent_events_notice'),
                  style: AppTextStyles.caption(
                    color: SmartNestPalette.active.accentFor(
                      AppColors.peachDark,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // 6. View Switcher & Quick Category Filters
              _buildViewSwitcherAndFilters(),

              const SizedBox(height: 16),

              // 2. Interactive Monthly Calendar (in Calendar View)
              if (_isCalendarView) ...[
                _buildMonthlyCalendar(allEvents),
                const SizedBox(height: 18),
              ],

              // 3. Upcoming Events Section / Selected Date Events
              _buildEventsHeader(displayedEvents.length),
              const SizedBox(height: 12),

              FadeTransition(
                opacity: _fadeAnimation,
                child: displayedEvents.isEmpty
                    ? _buildEmptyEventsState()
                    : Column(
                        children: displayedEvents.map((event) {
                          return _buildEventCard(context, event);
                        }).toList(),
                      ),
              ),

              const SizedBox(height: 24),

              // 8. Nursery Announcements Section
              _buildAnnouncementsSection(announcements),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. SCREEN HEADER
  // ===========================================================================
  Widget _buildIllustratedHeader(BuildContext context, ChildModel child) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: SmartNestPalette.active.surfaceColors([
            Color(0xFFEDE7F6), // Soft lavender
            Color(0xFFFFF3E6), // Soft peach
            Color(0xFFE8F4FD), // Soft sky blue
          ]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.lavender.withValues(alpha: 0.6),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A273449),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Joyful event banners, balloons, and star doodles CustomPainter
            Positioned.fill(
              child: CustomPaint(painter: _EventsHeaderDoodlePainter()),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (widget.showAppBarBackButton ||
                          Navigator.canPop(context)) ...[
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.palette.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: context.palette.border),
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                              color: context.palette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Events & Calendar',
                              style: AppTextStyles.screenTitle(
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Wonderful moments ahead! 🎈✨',
                              style: AppTextStyles.dashboardLabel(
                                color: SmartNestPalette.active.accentFor(
                                  AppColors.lavenderDark,
                                ),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Child Avatar
                      Tooltip(
                        message: 'Switch Child Profile',
                        child: InkWell(
                          onTap: () => _openChildSwitcher(context),
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: SmartNestPalette.active.accentFor(
                                  AppColors.lavenderDark,
                                ),
                                width: 2,
                              ),
                            ),
                            child: ChildAvatar(
                              emoji: child.avatarEmoji,
                              radius: 20,
                              isPresent: true,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Child Pill + Active Month Indicator (responsive row)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      InkWell(
                        onTap: () => _openChildSwitcher(context),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.card.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: context.palette.border),
                          ),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Icon(
                                Icons.face_rounded,
                                size: 15,
                                color: SmartNestPalette.active.accentFor(
                                  AppColors.lavenderDark,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                child.name,
                                style: AppTextStyles.badge(
                                  color: context.palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '• ${child.className}',
                                style: AppTextStyles.caption(
                                  color: context.palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: context.palette.card.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: context.palette.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_month_rounded,
                              size: 14,
                              color: SmartNestPalette.active.accentFor(
                                AppColors.skyBlueDark,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              DateFormat('MMMM y').format(_focusedMonth),
                              style: AppTextStyles.dataLabel(
                                color: context.palette.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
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
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 6. VIEW SWITCHER & FILTER CHIPS
  // ===========================================================================
  Widget _buildViewSwitcherAndFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Mode Switcher: Calendar View vs List View
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.palette.border),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  _buildToggleViewItem(
                    label: 'Calendar View',
                    icon: Icons.calendar_today_rounded,
                    isSelected: _isCalendarView,
                    onTap: () => _onViewModeToggled(true),
                  ),
                  _buildToggleViewItem(
                    label: 'List View',
                    icon: Icons.view_agenda_rounded,
                    isSelected: !_isCalendarView,
                    onTap: () => _onViewModeToggled(false),
                  ),
                ],
              ),
            ),
            if (_isCalendarView)
              TextButton.icon(
                onPressed: _goToToday,
                icon: Icon(
                  Icons.today_rounded,
                  size: 16,
                  color: SmartNestPalette.active.accentFor(
                    AppColors.skyBlueDark,
                  ),
                ),
                label: Text(
                  'Today',
                  style: AppTextStyles.dashboardLabel(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: SmartNestPalette.active.accentFor(
                      AppColors.skyBlueDark,
                    ),
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: context.palette.skyTint,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 12),

        // Horizontal Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: _categories.map((cat) {
              final isSelected = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(cat),
                  selected: isSelected,
                  onSelected: (_) => _onCategorySelected(cat),
                  backgroundColor: context.palette.card,
                  selectedColor: AppColors.skyBlueDark,
                  labelStyle: AppTextStyles.dashboardLabel(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : context.palette.textPrimary,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.skyBlueDark
                          : context.palette.border,
                    ),
                  ),
                  showCheckmark: false,
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildToggleViewItem({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.lavenderDark : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? Colors.white : context.palette.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.dashboardLabel(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : context.palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 2. INTERACTIVE MONTHLY CALENDAR
  // ===========================================================================
  Widget _buildMonthlyCalendar(List<PreschoolEvent> allEvents) {
    final year = _focusedMonth.year;
    final month = _focusedMonth.month;
    final firstDayOfMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    // Weekday: 1 (Mon) - 7 (Sun)
    final startingWeekday = firstDayOfMonth.weekday;

    final now = parentColomboWallClock(DateTime.now());

    return CustomCard(
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.lavender.withValues(alpha: 0.5),
      child: Column(
        children: [
          // Month navigation bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: context.palette.textPrimary,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: context.palette.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: context.palette.border),
                  ),
                ),
                onPressed: _goToPreviousMonth,
                tooltip: 'Previous Month'.tr(),
              ),
              Column(
                children: [
                  Text(
                    DateFormat('MMMM yyyy').format(_focusedMonth),
                    style: AppTextStyles.cardTitle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${allEvents.where((e) => e.dateTime.month == month && e.dateTime.year == year).length} events this month',
                    style: AppTextStyles.dataLabel(
                      color: SmartNestPalette.active.accentFor(
                        AppColors.lavenderDark,
                      ),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: context.palette.textPrimary,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: context.palette.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: context.palette.border),
                  ),
                ),
                onPressed: _goToNextMonth,
                tooltip: 'Next Month'.tr(),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Weekday Labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                .map((day) {
                  return Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: AppTextStyles.dashboardLabel(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ),
                  );
                })
                .toList(),
          ),

          const SizedBox(height: 8),

          // Days Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: (startingWeekday - 1) + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
              childAspectRatio: 0.96,
            ),
            itemBuilder: (context, index) {
              if (index < startingWeekday - 1) {
                return const SizedBox.shrink(); // Empty slot before month start
              }

              final dayNum = index - (startingWeekday - 2);
              final cellDate = DateTime(year, month, dayNum);
              final isToday =
                  cellDate.year == now.year &&
                  cellDate.month == now.month &&
                  cellDate.day == now.day;
              final isSelected =
                  cellDate.year == _selectedDate.year &&
                  cellDate.month == _selectedDate.month &&
                  cellDate.day == _selectedDate.day;

              // Find events on this date
              final dayEvents = allEvents.where((e) {
                return e.dateTime.year == cellDate.year &&
                    e.dateTime.month == cellDate.month &&
                    e.dateTime.day == cellDate.day;
              }).toList();

              return InkWell(
                onTap: () {
                  setState(() {
                    _selectedDate = cellDate;
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.skyBlueDark
                        : isToday
                        ? context.palette.skyTint.withValues(alpha: 0.6)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: isToday && !isSelected
                        ? Border.all(
                            color: SmartNestPalette.active.accentFor(
                              AppColors.skyBlueDark,
                            ),
                            width: 1.5,
                          )
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNum',
                        style: AppTextStyles.dataLabel(
                          fontSize: 13,
                          fontWeight: (isSelected || isToday)
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : isToday
                              ? AppColors.skyBlueDark
                              : context.palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (dayEvents.isNotEmpty)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: dayEvents.take(3).map((ev) {
                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white
                                    : _getCategoryColor(ev.category),
                                shape: BoxShape.circle,
                              ),
                            );
                          }).toList(),
                        )
                      else
                        const SizedBox(height: 5),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          // Legend for event categories
          Wrap(
            spacing: 12,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              _buildLegendDot(AppColors.lavenderDark, 'Celebration'),
              _buildLegendDot(AppColors.skyBlueDark, 'Meeting'),
              _buildLegendDot(AppColors.peachDark, 'Holiday'),
              _buildLegendDot(AppColors.mintGreenDark, 'Educational'),
              _buildLegendDot(const Color(0xFFE65100), 'School Event'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.caption(color: context.palette.textSecondary)
              .copyWith(fontSize: 10.5),
        ),
      ],
    );
  }

  // ===========================================================================
  // 3 & 4. UPCOMING EVENTS & EVENT CARDS
  // ===========================================================================
  Widget _buildEventsHeader(int count) {
    final title = _isCalendarView
        ? 'Events on ${DateFormat('EEE, MMM d').format(_selectedDate)}'
        : 'All Scheduled Events';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.sectionHeading(fontSize: 17),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.palette.border),
          ),
          child: Text(
            '$count found',
            style: AppTextStyles.dataLabel(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: context.palette.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEventCard(BuildContext context, PreschoolEvent event) {
    final currentRsvp = _rsvpState[event.id] ?? event.parentRsvpStatus;
    final currentReminder =
        _reminderState[event.id] ?? event.reminderPreference;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: CustomCard(
        padding: const EdgeInsets.all(16),
        borderColor: _getCategoryColor(event.category).withValues(alpha: 0.3),
        onTap: () => _openEventDetailsModal(context, event),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: Date badge, category pill, and RSVP status
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Date square badge
                Container(
                  width: 50,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _getCategoryBgColor(event.category),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _getCategoryColor(event.category)
                          .withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('MMM').format(event.dateTime).toUpperCase(),
                        style: AppTextStyles.dashboardLabel(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: _getCategoryColor(event.category),
                        ),
                      ),
                      Text(
                        '${event.dateTime.day}',
                        style: AppTextStyles.dataLabel(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _getCategoryColor(event.category),
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusPill(
                            label: event.category,
                            backgroundColor: _getCategoryBgColor(
                              event.category,
                            ),
                            textColor: _getCategoryColor(event.category),
                          ),
                          const Spacer(),
                          if (event.requiresRsvp) ...[
                            if (currentRsvp != null)
                              StatusPill(
                                label: currentRsvp,
                                backgroundColor: currentRsvp == 'Going'
                                    ? context.palette.mintTint
                                    : currentRsvp == 'Maybe'
                                    ? context.palette.yellowTint
                                    : SmartNestPalette.active.surfaceFor(
                                        const Color(0xFFFFEBEE),
                                      ),
                                textColor: currentRsvp == 'Going'
                                    ? AppColors.mintGreenDark
                                    : currentRsvp == 'Maybe'
                                    ? SmartNestPalette.active.accentFor(
                                        const Color(0xFFE65100),
                                      )
                                    : SmartNestPalette.active.accentFor(
                                        const Color(0xFFC62828),
                                      ),
                              )
                            else
                              StatusPill(
                                label: 'Requires RSVP',
                                backgroundColor: SmartNestPalette.active
                                    .surfaceFor(Color(0xFFEDE7F6)),
                                textColor: SmartNestPalette.active.accentFor(
                                  AppColors.lavenderDark,
                                ),
                              ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${event.illustrationEmoji} ${event.title}',
                        style: AppTextStyles.cardTitle(fontSize: 15),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Description preview
            Text(
              event.description,
              style: AppTextStyles.caption(color: context.palette.textPrimary)
                  .copyWith(height: 1.35),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 12),

            // Metadata row: Time, Location, Reminder
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: SmartNestPalette.active.surfaceFor(
                  const Color(0xFFF9FAFB),
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.palette.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 14,
                    color: context.palette.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    event.timeString,
                    style: AppTextStyles.dataLabel(
                      color: context.palette.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: context.palette.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      event.location,
                      style: AppTextStyles.caption(
                        color: context.palette.textPrimary,
                        fontSize: 11.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Bottom action row: Reminder info & Details trigger
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      currentReminder == 'None'
                          ? Icons.notifications_none_rounded
                          : Icons.notifications_active_rounded,
                      size: 14,
                      color: currentReminder == 'None'
                          ? context.palette.textSecondary
                          : AppColors.skyBlueDark,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      currentReminder == 'None'
                          ? 'No reminder'
                          : 'Reminder: $currentReminder',
                      style: AppTextStyles.dataLabel(
                        color: currentReminder == 'None'
                            ? context.palette.textSecondary
                            : AppColors.skyBlueDark,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => _openEventDetailsModal(context, event),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Row(
                    children: [
                      Text(
                        'View Details'.tr(),
                        style: AppTextStyles.dashboardLabel(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SmartNestPalette.active.accentFor(
                            AppColors.skyBlueDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 11,
                        color: SmartNestPalette.active.accentFor(
                          AppColors.skyBlueDark,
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
    );
  }

  Widget _buildEmptyEventsState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.palette.lavenderTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.event_available_rounded,
              size: 32,
              color: SmartNestPalette.active.accentFor(AppColors.lavenderDark),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _isCalendarView
                ? 'No Events on ${DateFormat('MMMM d').format(_selectedDate)}'
                : 'No Matching Events',
            style: AppTextStyles.cardTitle(fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            _isCalendarView
                ? 'A peaceful day for home activities and family time! Select another calendar date or switch to List View.'
                : 'Try selecting "All" or switching category filters to view upcoming preschool events.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: () {
              setState(() {
                _selectedCategory = 'All';
                _isCalendarView = false;
              });
            },
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                color: SmartNestPalette.active.accentFor(AppColors.skyBlueDark),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'View All Scheduled Events',
              style: AppTextStyles.button(
                color: SmartNestPalette.active.accentFor(AppColors.skyBlueDark),
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 8. NURSERY ANNOUNCEMENTS SECTION
  // ===========================================================================
  Widget _buildAnnouncementsSection(List<NurseryAnnouncement> announcements) {
    return CustomCard(
      padding: const EdgeInsets.all(18),
      gradient: LinearGradient(
        colors: SmartNestPalette.active.surfaceColors([
          Color(0xFFFFF9F2), // Soft cream
          Color(0xFFEDE7F6), // Soft lavender
        ]),
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: SmartNestPalette.active.accentFor(const Color(0xFFFFCC80)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.campaign_rounded,
                  size: 20,
                  color: SmartNestPalette.active.accentFor(AppColors.peachDark),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nursery Announcements'.tr(),
                      style: AppTextStyles.cardTitle(fontSize: 16),
                    ),
                    Text(
                      'Important notices & term guidelines',
                      style: AppTextStyles.caption().copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Announcement previews
          ...announcements.map((ann) {
            return InkWell(
              onTap: () => _openAnnouncementModal(context, ann),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.palette.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ann.iconEmoji, style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                ann.title,
                                style: AppTextStyles.cardTitle(fontSize: 13.5),
                              ),
                              if (ann.isUrgent) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: SmartNestPalette.active.surfaceFor(
                                      const Color(0xFFFFEBEE),
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Important',
                                    style: AppTextStyles.badge(
                                      color: SmartNestPalette.active.accentFor(
                                        const Color(0xFFC62828),
                                      ),
                                      fontWeight: FontWeight.w700,
                                    ).copyWith(fontSize: 9.5),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            ann.summary,
                            style: AppTextStyles.caption(
                              color: context.palette.textPrimary,
                            ).copyWith(fontSize: 11.5, height: 1.3),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${DateFormat('MMM d').format(ann.date)} • Tap to read full notice',
                            style:
                                AppTextStyles.caption(
                                  color: SmartNestPalette.active.accentFor(
                                    AppColors.skyBlueDark,
                                  ),
                                ).copyWith(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ===========================================================================
// HEADER DOODLE CUSTOM PAINTER (Balloons, Calendars, Confetti, Stars)
// ===========================================================================
class _EventsHeaderDoodlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x187E57C2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final fillPaint = Paint()
      ..color = const Color(0x14FF7043)
      ..style = PaintingStyle.fill;

    // Balloon 1 (Top right)
    final balloonCenter1 = Offset(size.width * 0.85, size.height * 0.28);
    canvas.drawCircle(balloonCenter1, 14, fillPaint);
    canvas.drawCircle(balloonCenter1, 14, paint);
    // String
    final path1 = Path()
      ..moveTo(balloonCenter1.dx, balloonCenter1.dy + 14)
      ..quadraticBezierTo(
        balloonCenter1.dx - 4,
        balloonCenter1.dy + 25,
        balloonCenter1.dx + 2,
        balloonCenter1.dy + 35,
      );
    canvas.drawPath(path1, paint);

    // Balloon 2
    final balloonCenter2 = Offset(size.width * 0.92, size.height * 0.45);
    canvas.drawCircle(
      balloonCenter2,
      10,
      fillPaint..color = const Color(0x1429B6F6),
    );
    canvas.drawCircle(
      balloonCenter2,
      10,
      paint..color = const Color(0x2029B6F6),
    );

    // Twinkling stars
    _drawStar(
      canvas,
      Offset(size.width * 0.65, size.height * 0.22),
      6,
      const Color(0x28FFA726),
    );
    _drawStar(
      canvas,
      Offset(size.width * 0.76, size.height * 0.70),
      5,
      const Color(0x257E57C2),
    );
    _drawStar(
      canvas,
      Offset(size.width * 0.12, size.height * 0.78),
      7,
      const Color(0x2529B6F6),
    );

    // Calendar page sketch (Bottom right)
    final calRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.70, size.height * 0.35, 26, 26),
      const Radius.circular(5),
    );
    canvas.drawRRect(calRect, paint..color = const Color(0x1A7E57C2));
    canvas.drawLine(
      Offset(size.width * 0.70, size.height * 0.35 + 7),
      Offset(size.width * 0.70 + 26, size.height * 0.35 + 7),
      paint,
    );
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
    final starPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    for (int i = 0; i < 4; i++) {
      path.moveTo(center.dx, center.dy - radius);
      path.lineTo(center.dx + radius * 0.25, center.dy);
      path.lineTo(center.dx + radius, center.dy);
      path.lineTo(center.dx + radius * 0.35, center.dy + radius * 0.35);
      path.lineTo(center.dx + radius * 0.6, center.dy + radius);
      path.lineTo(center.dx, center.dy + radius * 0.45);
      path.lineTo(center.dx - radius * 0.6, center.dy + radius);
      path.lineTo(center.dx - radius * 0.35, center.dy + radius * 0.35);
      path.lineTo(center.dx - radius, center.dy);
      path.lineTo(center.dx - radius * 0.25, center.dy);
      path.close();
    }
    canvas.drawPath(path, starPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
