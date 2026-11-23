import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Friendly robot face used across the AI screens.
class SmartNestAIMascot extends StatefulWidget {
  final double size;
  final bool animate;

  const SmartNestAIMascot({super.key, this.size = 72, this.animate = true});

  @override
  State<SmartNestAIMascot> createState() => _SmartNestAIMascotState();
}

class _SmartNestAIMascotState extends State<SmartNestAIMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (widget.animate && !reduce) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'SmartNest AI buddy',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final dy = widget.animate && !MediaQuery.disableAnimationsOf(context)
              ? (_controller.value - 0.5) * 6
              : 0.0;
          return Transform.translate(offset: Offset(0, dy), child: child);
        },
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: widget.size * 0.02,
                child: Container(
                  width: widget.size * 0.08,
                  height: widget.size * 0.16,
                  decoration: BoxDecoration(
                    color: AppColors.lavenderDark,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: Container(
                  width: widget.size * 0.16,
                  height: widget.size * 0.16,
                  decoration: const BoxDecoration(
                    color: AppColors.softYellow,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Container(
                width: widget.size * 0.78,
                height: widget.size * 0.62,
                margin: EdgeInsets.only(top: widget.size * 0.12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE7D8FF), Color(0xFFD4EBFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(widget.size * 0.28),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _eye(widget.size * 0.12),
                        SizedBox(width: widget.size * 0.1),
                        _eye(widget.size * 0.12),
                      ],
                    ),
                    SizedBox(height: widget.size * 0.06),
                    Container(
                      width: widget.size * 0.22,
                      height: widget.size * 0.08,
                      decoration: BoxDecoration(
                        color: AppColors.lavenderDark,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _eye(double size) {
    return Container(
      width: size,
      height: size,
      decoration:  BoxDecoration(
        color: context.palette.textPrimary,
        shape: BoxShape.circle,
      ),
    );
  }
}
