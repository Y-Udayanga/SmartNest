import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/onboarding_page_indicator.dart';
import '../widgets/smartnest_brand_widget.dart';
import 'login_placeholder_screen.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Data model representing a single onboarding page
class OnboardingPageModel {
  final int index;
  final String title;
  final String description;
  final String badgeText;
  final IconData badgeIcon;
  final Color primaryColor;
  final Color lightColor;
  final Widget Function(Animation<double>) illustrationBuilder;

  const OnboardingPageModel({
    required this.index,
    required this.title,
    required this.description,
    required this.badgeText,
    required this.badgeIcon,
    required this.primaryColor,
    required this.lightColor,
    required this.illustrationBuilder,
  });
}

/// Interactive four-page onboarding experience introducing SmartNest's benefits
/// for parents, teachers, and nursery administrators.
class OnboardingScreen extends StatefulWidget {
  final bool enableContinuousAnimation;

  const OnboardingScreen({super.key, this.enableContinuousAnimation = true});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _floatAnimController;
  int _currentPage = 0;

  // The 4 onboarding pages specified in Prompt 2
  static List<OnboardingPageModel> get _pages => [
    OnboardingPageModel(
      index: 0,
      title: 'Welcome to SmartNest!',
      description: 'A smarter, happier way to connect families, teachers, and nursery schools.',
      badgeText: 'Preschool Community',
      badgeIcon: Icons.cottage_rounded,
      primaryColor: AppColors.skyBlueDark,
      lightColor: SmartNestPalette.active.skyTint,
      illustrationBuilder: (anim) =>
          WelcomeOnboardingIllustration(floatAnimation: anim),
    ),
    OnboardingPageModel(
      index: 1,
      title: 'Every Little Moment Matters',
      description: 'Parents can follow their child\'s activities, attendance, meals, and nursery experiences.',
      badgeText: 'Stay Connected',
      badgeIcon: Icons.favorite_rounded,
      primaryColor: AppColors.peachDark,
      lightColor: SmartNestPalette.active.peachTint,
      illustrationBuilder: (anim) =>
          ConnectedOnboardingIllustration(floatAnimation: anim),
    ),
    OnboardingPageModel(
      index: 2,
      title: 'Making Teaching Easier',
      description: 'Help teachers manage classrooms, record observations, plan lessons, and organize daily activities.',
      badgeText: 'Empower Teachers',
      badgeIcon: Icons.auto_stories_rounded,
      primaryColor: AppColors.mintGreenDark,
      lightColor: SmartNestPalette.active.mintTint,
      illustrationBuilder: (anim) =>
          TeacherOnboardingIllustration(floatAnimation: anim),
    ),
    OnboardingPageModel(
      index: 3,
      title: 'Learning Together, Every Day',
      description: 'SmartNest brings families and educators together with helpful tools and AI-inspired learning experiences.',
      badgeText: 'Grow Together',
      badgeIcon: Icons.auto_awesome_rounded,
      primaryColor: AppColors.lavenderDark,
      lightColor: SmartNestPalette.active.lavenderTint,
      illustrationBuilder: (anim) =>
          CommunityOnboardingIllustration(floatAnimation: anim),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    _floatAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    if (widget.enableContinuousAnimation) {
      _floatAnimController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _floatAnimController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.animateToPage(
        _currentPage + 1,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.animateToPage(
        _currentPage - 1,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
    );
  }

  void _completeOnboarding() {
    AuthRepositoryProvider.instance.completeOnboarding();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const LoginPlaceholderScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 450),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activePage = _pages[_currentPage];
    final isLastPage = _currentPage == _pages.length - 1;
    final prefersReducedMotion = MediaQuery.of(context).disableAnimations;

    final floatAnimation = prefersReducedMotion
        ? const AlwaysStoppedAnimation(0.0)
        : _floatAnimController;

    return PopScope(
      canPop: _currentPage == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentPage > 0) {
          _previousPage();
        }
      },
      child: Scaffold(
        backgroundColor: SmartNestPalette.active.background,
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                SmartNestPalette.active.background,
                activePage.lightColor.withValues(alpha: 0.35),
                SmartNestPalette.active.background,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Top Header Bar: SmartNest Logo & Skip Button
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 8.0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Back Button on left (when page > 0), else brand
                      if (_currentPage > 0)
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 20,
                          ),
                          color: SmartNestPalette.active.textPrimary,
                          tooltip: l10n?.back ?? 'Previous',
                          onPressed: _previousPage,
                        )
                      else
                        const SmartNestBrandWidget(
                          compact: true,
                          logoSize: 26,
                          showText: false,
                        ),

                      // Skip Button on right
                      if (!isLastPage)
                        TextButton(
                          onPressed: _completeOnboarding,
                          style: TextButton.styleFrom(
                            foregroundColor: SmartNestPalette.active.textSecondary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                          ),
                          child: Text(
                            l10n?.skip ?? 'Skip',
                            style: AuthTextStyles.formLabel(
                              color: SmartNestPalette.active.textSecondary,
                              fontSize: 14.5,
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 48), // balance header
                    ],
                  ),
                ),

                // Main Swipeable PageView
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    itemCount: _pages.length,
                    itemBuilder: (context, index) {
                      final page = _pages[index];
                      return _buildPageContent(page, floatAnimation);
                    },
                  ),
                ),

                // Bottom Navigation & Indicator Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Animated Page Indicators
                      OnboardingPageIndicator(
                        count: _pages.length,
                        currentPage: _currentPage,
                        activeColor: activePage.primaryColor,
                        onDotTapped: _goToPage,
                      ),
                      const SizedBox(height: 22),

                      // Bottom Buttons: Back / Next or Get Started
                      if (isLastPage)
                        // Prominent Get Started button on final page
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.skyBlueDark,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                            ),
                            onPressed: _completeOnboarding,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  l10n?.getStarted ?? 'Get Started',
                                  style: AuthTextStyles.button(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        // Next & Back controls on intermediate pages
                        Row(
                          children: [
                            if (_currentPage > 0)
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: SmartNestPalette.active.textPrimary,
                                  side:  BorderSide(
                                    color: SmartNestPalette.active.border,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                ),
                                onPressed: _previousPage,
                                child: Text(
                                  l10n?.back ?? 'Back',
                                  style: AuthTextStyles.formLabel(
                                    color: SmartNestPalette.active.textPrimary,
                                  ),
                                ),
                              ),
                            if (_currentPage > 0) const SizedBox(width: 14),
                            Expanded(
                              child: SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: activePage.primaryColor,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  onPressed: _nextPage,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        l10n?.next ?? 'Next',
                                        style: AuthTextStyles.button(
                                          color: Colors.white,
                                          fontSize: 15.5,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 18,
                                      ),
                                    ],
                                  ),
                                ),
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
        ),
      ),
    );
  }

  Widget _buildPageContent(
    OnboardingPageModel page,
    Animation<double> floatAnimation,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 12),

                // Category / Benefit Pill (scales down if viewport is very narrow)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: page.lightColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: page.primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          page.badgeIcon,
                          size: 15,
                          color: page.primaryColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          page.badgeText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: page.primaryColor,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Animated Illustration Container (scales down gracefully on compact screens)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: page.illustrationBuilder(floatAnimation),
                ),

                const SizedBox(height: 20),

                // Page Title
                Text(
                  page.title,
                  textAlign: TextAlign.center,
                  style: AuthTextStyles.onboardingTitle(
                    fontSize: 26,
                    color: SmartNestPalette.active.textPrimary,
                  ),
                ),

                const SizedBox(height: 12),

                // Page Description
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Text(
                    page.description,
                    textAlign: TextAlign.center,
                    style: AuthTextStyles.description(
                      fontSize: 15,
                      color: SmartNestPalette.active.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }
}
