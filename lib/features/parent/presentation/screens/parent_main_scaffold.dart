import '../../../ai/presentation/screens/ai_chatbot_screen.dart';
import '../../../../core/widgets/dashboard_footer.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/widgets/smartnest_dashboard_app_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models/user_role.dart';

import '../../data/parent_module_environment.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dashboard_states.dart';
import '../../data/dashboard/firestore_parent_dashboard_gateway.dart';
import '../../data/dashboard/parent_dashboard_controller.dart';
import '../../data/parent_repository_factory.dart';
import '../../data/repositories/firebase_parent_repository.dart';
import '../../data/repositories/parent_child_repository.dart';
import '../../data/sources/firebase_parent_auth_session.dart';
import '../session/parent_child_scope.dart';
import 'parent_home_dashboard_screen.dart';
import 'child_daily_activity_screen.dart';
import 'parent_events_calendar_screen.dart';
import 'parent_child_summary_screen.dart';
import 'parent_profile_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class ParentMainScaffold extends StatefulWidget {
  final int initialIndex;
  final ParentChildRepository? repository;

  const ParentMainScaffold({super.key, this.initialIndex = 0, this.repository});

  @override
  State<ParentMainScaffold> createState() => _ParentMainScaffoldState();
}

class _ParentMainScaffoldState extends State<ParentMainScaffold> {
  late int _currentIndex;
  late final ParentChildRepository _repository;
  late final bool _ownsRepository;
  ParentDashboardController? _dashboard;
  bool _ownsDashboard = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 4);
    _ownsRepository = widget.repository == null;
    _repository = widget.repository ?? ParentRepositoryFactory.create();
    ParentChildSessionBinding.attach(_repository);
    _repository.addListener(_onDirectory);
    if (_repository.state.isLoading) {
      unawaited(_repository.loadAuthorizedChildren());
    }
    if (ParentModuleEnvironment.instance.attachFirestore &&
        _repository is FirebaseParentRepository) {
      _dashboard = ParentDashboardController(
        gateway: FirestoreParentDashboardGateway(),
        authSession: FirebaseParentAuthSession(),
      );
      _ownsDashboard = true;
    }
  }

  void _onDirectory() {
    final dashboard = _dashboard;
    if (dashboard == null) return;
    if (!_repository.state.isReady) {
      dashboard.watch(null);
      return;
    }
    dashboard.watch(_repository.dashboardSubject);
  }

  @override
  void dispose() {
    _repository.removeListener(_onDirectory);
    ParentChildSessionBinding.detach(_repository);
    if (_ownsDashboard) {
      _dashboard?.dispose();
    }
    if (_ownsRepository) {
      _repository.dispose();
    }
    super.dispose();
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titles = [
      l10n?.parentDashboardTitle ?? 'Parent Portal',
      l10n?.activitiesTitle ?? 'Daily Activities',
      l10n?.eventsTitle ?? 'Events & Calendar',
      l10n?.childOverview ?? 'Child Summary',
      l10n?.profileTitle ?? 'My Profile',
    ];
    return Scaffold(
      floatingActionButton: const AIChatbotButton(),
      appBar: SmartNestDashboardAppBar(
        role: UserRole.parent,
        title: titles[_currentIndex],
        showLogout: false,
        leading: _currentIndex != 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => _onTabTapped(0),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              )
            : null,
      ),
      body: _buildContent(context),
      bottomNavigationBar: DashboardFooter(navigation: _navigationBar(l10n)),
    );
  }

  Widget _buildContent(BuildContext context) {
    return ParentChildScope(
      repository: _repository,
      child: AnimatedBuilder(
        animation: _repository,
        builder: (context, _) {
          // Profile access remains available even before a child is linked.
          if (_currentIndex == 4) return const ParentProfileScreen();
          final state = _repository.state;
          if (state.isLoading) {
            return Scaffold(
              backgroundColor: context.palette.background,
              body: AppLoadingIndicator(
                key: Key('parent_children_loading'),
                message: 'Loading linked children',
              ),
            );
          }
          if (state.isPermissionDenied) {
            return Scaffold(
              backgroundColor: context.palette.background,
              body: AppErrorState(
                key: const Key('parent_children_denied'),
                title: 'Access denied',
                message: state.message,
                onRetry: _repository.loadAuthorizedChildren,
              ),
            );
          }
          if (state.isEmpty) {
            return Scaffold(
              backgroundColor: context.palette.background,
              body: AppEmptyState(
                key: const Key('parent_children_empty'),
                title: 'No linked children',
                message: state.message,
                icon: Icons.family_restroom_rounded,
                actionLabel: 'Refresh',
                onAction: _repository.loadAuthorizedChildren,
              ),
            );
          }
          if (state.isFailure) {
            return Scaffold(
              backgroundColor: context.palette.background,
              body: AppErrorState(
                key: const Key('parent_children_failure'),
                title: 'Could not load children',
                message: state.message,
                onRetry: _repository.loadAuthorizedChildren,
              ),
            );
          }
          return _readyScaffold();
        },
      ),
    );
  }

  Widget _readyScaffold() {
    final List<Widget> screens = [
      ParentHomeDashboardScreen(
        onNavigateTab: _onTabTapped,
        dashboard: _dashboard,
      ),
      const ChildDailyActivityScreen(showAppBarBackButton: false),
      const ParentEventsCalendarScreen(showAppBarBackButton: false),
      ParentChildSummaryScreen(
        showAppBarBackButton: false,
        onNavigateTab: _onTabTapped,
      ),
      const ParentProfileScreen(),
    ];

    return IndexedStack(index: _currentIndex, children: screens);
  }

  Widget _navigationBar(AppLocalizations? l10n) => Container(
    decoration: BoxDecoration(
      color: context.palette.card,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      boxShadow: [
        BoxShadow(
          color: const Color(0x12273449),
          blurRadius: 18,
          offset: const Offset(0, -4),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: context.palette.card,
        selectedItemColor: AppColors.skyBlueDark,
        unselectedItemColor: context.palette.textMuted,
        selectedLabelStyle: AppTextStyles.navLabel(
          color: AppColors.skyBlueDark,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: AppTextStyles.navLabel(
          color: context.palette.textMuted,
          fontWeight: FontWeight.w500,
        ),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_outlined),
            activeIcon: const Icon(Icons.home_rounded),
            label: l10n?.navHome ?? 'Home',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.palette_outlined),
            activeIcon: const Icon(Icons.palette_rounded),
            label: l10n?.navActivities ?? 'Activities',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.calendar_month_outlined),
            activeIcon: const Icon(Icons.calendar_month_rounded),
            label: l10n?.calendar ?? 'Calendar',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.assessment_outlined),
            activeIcon: const Icon(Icons.assessment_rounded),
            label: 'Overview',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline_rounded),
            activeIcon: const Icon(Icons.person_rounded),
            label: l10n?.navProfile ?? 'Profile',
          ),
        ],
      ),
    ),
  );
}
