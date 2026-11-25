import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/auth_text_styles.dart';
import '../../data/repositories/auth_repository.dart';
import '../../services/startup_routing_handler.dart';
import '../widgets/animated_logo_component.dart';
import '../widgets/splash_illustration.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Animated Splash Screen for SmartNest.
/// Introduces the application with warm pastel aesthetics, coordinated animations,
/// and routes to the correct screen based on mock authentication and onboarding status.
class SplashScreen extends StatefulWidget {
  final Duration minDisplayDuration;
  final bool autoNavigate;
  final bool simulateError;
  final bool enableContinuousAnimation;
  final Duration initDelay;
  final AuthRepository? authRepository;

  const SplashScreen({
    super.key,
    this.minDisplayDuration = const Duration(milliseconds: 1600),
    this.initDelay = const Duration(milliseconds: 800),
    this.autoNavigate = true,
    this.simulateError = false,
    this.enableContinuousAnimation = true,
    this.authRepository,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _logoAnimController;
  late final AnimationController _floatAnimController;

  bool _hasNavigated = false;
  bool _hasError = false;
  String? _errorMessage;
  bool _isRetrying = false;

  @override
  void initState() {
    super.initState();

    // 1. Coordinated logo & tagline entrance animation (1.2 seconds)
    _logoAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // 2. Continuous gentle floating movement for clouds, stars, and preschool scene
    _floatAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    if (widget.enableContinuousAnimation) {
      _floatAnimController.repeat(reverse: true);
    }

    _logoAnimController.forward();

    // 3. Initiate startup initialization flow
    if (widget.autoNavigate) {
      _startInitialization();
    }
  }

  Future<void> _startInitialization() async {
    setState(() {
      _hasError = false;
      _errorMessage = null;
    });

    final stopwatch = Stopwatch()..start();

    try {
      final authRepo = widget.authRepository ?? AuthRepositoryProvider.instance;
      final authState = await authRepo.initialize(
        simulateError: widget.simulateError,
        delay: widget.initDelay,
      );

      if (authState.hasError) {
        if (!mounted) return;
        _floatAnimController.stop();
        setState(() {
          _hasError = true;
          _errorMessage =
              authState.errorMessage ?? 'Something went wrong during startup.';
        });
        return;
      }

      // Ensure minimum display duration so animation finishes gracefully
      final elapsed = stopwatch.elapsed;
      if (elapsed < widget.minDisplayDuration) {
        await Future.delayed(widget.minDisplayDuration - elapsed);
      }

      if (!mounted || _hasNavigated) return;
      _hasNavigated = true;
      _floatAnimController.stop();

      StartupRoutingHandler.navigateFromSplash(context, authState);
    } catch (e) {
      if (!mounted) return;
      _floatAnimController.stop();
      setState(() {
        _hasError = true;
        _errorMessage =
            'Could not load profile session. Tap retry or continue.';
      });
    }
  }

  Future<void> _retryInitialization() async {
    setState(() => _isRetrying = true);
    await _startInitialization();
    if (mounted) {
      setState(() => _isRetrying = false);
    }
  }

  void _safeFallbackNavigation() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    StartupRoutingHandler.navigateFromSplash(
      context,
      (widget.authRepository ?? AuthRepositoryProvider.instance).state,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final prefersReducedMotion = MediaQuery.of(context).disableAnimations;
    if (prefersReducedMotion && !_logoAnimController.isCompleted) {
      _logoAnimController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _logoAnimController.dispose();
    _floatAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefersReducedMotion = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration:  BoxDecoration(
          // Warm pastel gradient consistent with SmartNest design guidelines
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              context.palette.background,
              context.palette.skyTint,
              context.palette.mintTint,
            ],
            stops: [0.0, 0.6, 1.0],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 16.0,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Spacer(flex: 2),

                          // Coordinated animated logo & app name & tagline
                          AnimatedLogoComponent(
                            animationController: _logoAnimController,
                            logoSize: 96,
                          ),

                          const SizedBox(height: 28),

                          // Preschool-themed floating illustration
                          SplashIllustration(
                            floatAnimation: prefersReducedMotion
                                ? const AlwaysStoppedAnimation(0.0)
                                : _floatAnimController,
                          ),

                          const Spacer(flex: 3),

                          // Bottom Status: Loading Indicator OR Error Card
                          if (_hasError)
                            _buildErrorCard()
                          else
                            _buildLoadingIndicator(),

                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Attractive pastel loading indicator with helpful context message
  Widget _buildLoadingIndicator() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.8,
            valueColor: AlwaysStoppedAnimation<Color>(
              AppColors.skyBlueDark.withValues(alpha: 0.85),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Preparing SmartNest...',
          style: AuthTextStyles.description(
            fontSize: 13,
            color: context.palette.textSecondary.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  /// Friendly error card with retry action and safe fallback
  Widget _buildErrorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
        boxShadow:  [
          BoxShadow(
            color: context.palette.shadow,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFECEC),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  color: AppColors.error,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _errorMessage ?? 'Initialization encountered an issue.',
                  style: AuthTextStyles.validationError(fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                onPressed: _safeFallbackNavigation,
                child: Text(
                  'Continue Anyway',
                  style: AuthTextStyles.profileDetail(
                    color: context.palette.textSecondary,
                  ),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primarySkyBlue,
                  foregroundColor: context.palette.textPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isRetrying ? null : _retryInitialization,
                icon: _isRetrying
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  _isRetrying ? 'Retrying...' : 'Retry',
                  style: AuthTextStyles.formLabel(fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
