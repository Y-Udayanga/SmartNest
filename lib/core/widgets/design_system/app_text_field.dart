import 'package:flutter/material.dart';
import '../../localization/app_strings.dart';
import '../../theme/app_dark_tokens.dart';
import '../../theme/smart_nest_palette.dart';

/// AppTextField: Central text input field.
/// Specifications:
/// - Fixed min height 56
/// - Floating / clear label
/// - Consistent 1px border (#26334F), focus (#4C8DFF), error (#F87171)
/// - Error text shown BELOW the field (never breaks height/alignment)
/// - Character counter INSIDE the right edge (never floats outside)
class AppTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String? initialValue;
  final String? label;
  final String? hintText;
  final String? errorText;
  final int? maxLength;
  final int maxLines;
  final int? minLines;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool enabled;
  final bool readOnly;
  final FocusNode? focusNode;
  final TextCapitalization textCapitalization;

  const AppTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.label,
    this.hintText,
    this.errorText,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.obscureText = false,
    this.keyboardType,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.onTap,
    this.enabled = true,
    this.readOnly = false,
    this.focusNode,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late TextEditingController _effectiveController;
  late FocusNode _effectiveFocusNode;
  bool _ownsController = false;
  bool _ownsFocusNode = false;
  int _charCount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _effectiveController = widget.controller!;
    } else {
      _effectiveController = TextEditingController(text: widget.initialValue);
      _ownsController = true;
    }
    _charCount = _effectiveController.text.length;
    _effectiveController.addListener(_onTextChanged);

    if (widget.focusNode != null) {
      _effectiveFocusNode = widget.focusNode!;
    } else {
      _effectiveFocusNode = FocusNode();
      _ownsFocusNode = true;
    }
    _effectiveFocusNode.addListener(_onFocusChanged);
  }

  void _onTextChanged() {
    if (mounted && widget.maxLength != null) {
      setState(() {
        _charCount = _effectiveController.text.length;
      });
    }
  }

  void _onFocusChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _effectiveController.removeListener(_onTextChanged);
    if (_ownsController) {
      _effectiveController.dispose();
    }
    _effectiveFocusNode.removeListener(_onFocusChanged);
    if (_ownsFocusNode) {
      _effectiveFocusNode.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final isFocused = _effectiveFocusNode.hasFocus;

    Color currentBorderColor;
    if (hasError) {
      currentBorderColor = palette.isDark ? AppColorsDark.danger : const Color(0xFFDC2626);
    } else if (isFocused) {
      currentBorderColor = palette.isDark ? AppColorsDark.primary : palette.sky;
    } else {
      currentBorderColor = palette.border;
    }

    final showInlineCounter = widget.maxLength != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(
              widget.label!.tr(context),
              style: AppTypography.caption(
                color: hasError
                    ? (palette.isDark ? AppColorsDark.danger : const Color(0xFFDC2626))
                    : (isFocused
                        ? (palette.isDark ? AppColorsDark.primary : palette.sky)
                        : palette.textSecondary),
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
        Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(
            color: widget.enabled
                ? palette.card
                : (palette.isDark
                    ? AppColorsDark.surfaceElevated
                    : const Color(0xFFF1F5F9)),
            borderRadius: AppRadius.inputRadius,
            border: Border.all(color: currentBorderColor, width: 1.0),
          ),
          child: Stack(
            children: [
              TextFormField(
                controller: _effectiveController,
                focusNode: _effectiveFocusNode,
                enabled: widget.enabled,
                readOnly: widget.readOnly,
                obscureText: widget.obscureText,
                keyboardType: widget.keyboardType,
                textCapitalization: widget.textCapitalization,
                maxLines: widget.maxLines,
                minLines: widget.minLines,
                maxLength: widget.maxLength,
                style: AppTypography.body(
                  color: widget.enabled
                      ? palette.textPrimary
                      : palette.textMuted,
                ),
                cursorColor: palette.isDark ? AppColorsDark.primary : palette.sky,
                onChanged: widget.onChanged,
                onTap: widget.onTap,
                buildCounter: (
                  _, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) =>
                    null, // suppresses floating outer counter
                decoration: InputDecoration(
                  hintText: widget.hintText?.tr(context),
                  hintStyle: AppTypography.body(
                    color: AppColorsDark.textDisabled,
                  ),
                  prefixIcon: widget.prefixIcon,
                  suffixIcon: showInlineCounter
                      ? null
                      : widget.suffixIcon,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  contentPadding: EdgeInsets.fromLTRB(
                    widget.prefixIcon != null ? 8 : 16,
                    16,
                    showInlineCounter ? 70 : (widget.suffixIcon != null ? 8 : 16),
                    16,
                  ),
                ),
              ),
              if (showInlineCounter)
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColorsDark.surfaceElevated,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColorsDark.border, width: 0.5),
                    ),
                    child: Text(
                      '$_charCount/${widget.maxLength}',
                      style: AppTypography.caption(
                        color: _charCount > widget.maxLength!
                            ? AppColorsDark.danger
                            : AppColorsDark.textSecondary,
                        fontWeight: FontWeight.w500,
                      ).copyWith(fontSize: 10),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (hasError) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 6),
            child: Text(
              widget.errorText!.tr(context),
              style: AppTypography.caption(
                color: AppColorsDark.danger,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }
}
