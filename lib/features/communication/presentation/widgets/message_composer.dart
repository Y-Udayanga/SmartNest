import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/attachment_model.dart';
import 'mock_attachment_picker.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Interactive message input composer adhering to Requirement 6:
/// - Text input with multiline expanding support
/// - Working attachment picker action
/// - Active attachment chip preview with removal
/// - Character limit feedback (500 max characters)
/// - Input validation on Send button
/// - Clears input and triggers onSend callback
class MessageComposer extends StatefulWidget {
  final Function(String content, AttachmentMetadata? attachment) onSendMessage;
  final int maxCharacters;

  const MessageComposer({
    super.key,
    required this.onSendMessage,
    this.maxCharacters = 500,
  });

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  AttachmentMetadata? _selectedAttachment;
  int _charCount = 0;

  @override
  void initState() {
    super.initState();
    _textController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {
      _charCount = _textController.text.length;
    });
  }

  bool get _canSend {
    final hasText = _textController.text.trim().isNotEmpty;
    final hasAttachment = _selectedAttachment != null;
    final withinLimit = _charCount <= widget.maxCharacters;
    return (hasText || hasAttachment) && withinLimit;
  }

  void _handleSend() {
    if (!_canSend) return;

    final content = _textController.text.trim();
    final attachment = _selectedAttachment;

    // Reset local composer state
    _textController.clear();
    setState(() {
      _selectedAttachment = null;
      _charCount = 0;
    });

    // Notify parent
    widget.onSendMessage(content, attachment);
  }

  void _openAttachmentPicker() async {
    final attachment = await MockAttachmentPicker.show(context);
    if (attachment != null && mounted) {
      setState(() {
        _selectedAttachment = attachment;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNearLimit = _charCount > (widget.maxCharacters * 0.85);
    final isOverLimit = _charCount > widget.maxCharacters;

    return Container(
      decoration: BoxDecoration(
        color: context.palette.card,
        border: Border(
          top: BorderSide(color: context.palette.border, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0x0A273449),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom > 0 ? 8 : 16,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selected Attachment Chip if any
            if (_selectedAttachment != null) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8, left: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.surfaceFor(
                      _selectedAttachment!.type.backgroundColor,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedAttachment!.type.color.withValues(
                        alpha: 0.3,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _selectedAttachment!.thumbnailEmoji,
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _selectedAttachment!.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedAttachment = null;
                          });
                        },
                        child: Icon(
                          Icons.cancel_rounded,
                          size: 18,
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Input Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Working Mock Attachment Button (Requirement 7)
                IconButton(
                  key: const Key('message_composer_attachment_button'),
                  tooltip: 'Attach demonstration file',
                  icon: Icon(
                    Icons.attach_file_rounded,
                    color: context.palette.sky,
                    size: 22,
                  ),
                  onPressed: _openAttachmentPicker,
                ),

                // Expanded Text Field
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: context.palette.background,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isOverLimit
                            ? context.palette.accentFor(AppColors.error)
                            : context.palette.border,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: TextField(
                      key: const Key('message_composer_input'),
                      controller: _textController,
                      focusNode: _focusNode,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      style: AppTextStyles.body(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Type a message to teacher/parent...',
                        hintStyle: AppTextStyles.caption(
                          fontSize: 13,
                          color: context.palette.textMuted,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Send Button with animated activation
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: _canSend
                        ? AppColors.skyBlueDark
                        : context.palette.border,
                    child: IconButton(
                      key: const Key('message_composer_send_button'),
                      icon: const Icon(Icons.send_rounded, size: 18),
                      color: _canSend
                          ? Colors.white
                          : context.palette.textMuted,
                      onPressed: _canSend ? _handleSend : null,
                    ),
                  ),
                ),
              ],
            ),

            // Character limit feedback (Requirement 6)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 52, right: 12),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    'Simulated in-memory delivery only',
                    style: AppTextStyles.caption(
                      fontSize: 10.5,
                      color: context.palette.textMuted,
                    ),
                  ),
                  Text(
                    '$_charCount/${widget.maxCharacters}',
                    key: const Key('message_composer_char_count'),
                    style: AppTextStyles.caption(
                      fontSize: 10.5,
                      fontWeight: isNearLimit
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isOverLimit
                          ? AppColors.error
                          : (isNearLimit
                                ? context.palette.accentFor(AppColors.warning)
                                : context.palette.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
