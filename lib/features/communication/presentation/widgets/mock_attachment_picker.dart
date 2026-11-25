import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/models/attachment_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Interactive demonstration attachment picker sheet (Requirement 7).
/// Allows parents and teachers to select from bundled demonstration media,
/// documents, and classroom notices without relying on real local filesystem or cloud upload.
class MockAttachmentPicker extends StatefulWidget {
  final ValueChanged<AttachmentMetadata> onAttachmentSelected;

  const MockAttachmentPicker({super.key, required this.onAttachmentSelected});

  static Future<AttachmentMetadata?> show(BuildContext context) {
    return showModalBottomSheet<AttachmentMetadata>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MockAttachmentPicker(
        onAttachmentSelected: (att) => Navigator.pop(ctx, att),
      ),
    );
  }

  @override
  State<MockAttachmentPicker> createState() => _MockAttachmentPickerState();
}

class _MockAttachmentPickerState extends State<MockAttachmentPicker>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final attachments = AttachmentMetadata.bundledDemoAttachments;
    final photos = attachments
        .where((a) => a.type == AttachmentType.image)
        .toList();
    final docs = attachments
        .where((a) => a.type == AttachmentType.document)
        .toList();
    final notices = attachments
        .where((a) => a.type == AttachmentType.classroomNotice)
        .toList();

    return Container(
      decoration:  BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: context.palette.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Attach Demonstration File',
                    style: AppTextStyles.cardTitle(fontSize: 17),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Select bundled classroom sample (No cloud upload)',
                    style: AppTextStyles.caption(fontSize: 12),
                  ),
                ],
              ),
              IconButton(
                icon:  Icon(
                  Icons.close_rounded,
                  color: context.palette.textSecondary,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Tab bar
          Container(
            height: 42,
            decoration: BoxDecoration(
              color: context.palette.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.border),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: AppColors.skyBlueDark,
                borderRadius: BorderRadius.circular(10),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: context.palette.textSecondary,
              labelStyle: AppTextStyles.dashboardLabel(fontSize: 12.5),
              tabs: const [
                Tab(text: 'Photos 🎨'),
                Tab(text: 'Docs 📄'),
                Tab(text: 'Notices 📌'),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Tab views
          Flexible(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAttachmentList(photos),
                _buildAttachmentList(docs),
                _buildAttachmentList(notices),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentList(List<AttachmentMetadata> items) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          'No demo items in this category.',
          style: AppTextStyles.caption(),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      itemCount: items.length,
      separatorBuilder: (_, _) =>
           Divider(height: 1, color: context.palette.border),
      itemBuilder: (context, index) {
        final item = items[index];
        return InkWell(
          onTap: () => widget.onAttachmentSelected(item),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: item.type.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: item.type.color.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      item.thumbnailEmoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: AppTextStyles.cardTitle(fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.fileName} • ${item.fileSizeFormatted}',
                        style: AppTextStyles.caption(
                          fontSize: 11.5,
                          color: context.palette.textMuted,
                        ),
                      ),
                      if (item.description != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          item.description!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption(fontSize: 11),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                 Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: context.palette.textMuted,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
