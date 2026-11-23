import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

/// Categories of mock demonstration attachments for SmartNest communication.
enum AttachmentType {
  image,
  document,
  classroomNotice;

  String get label {
    switch (this) {
      case AttachmentType.image:
        return 'Photo';
      case AttachmentType.document:
        return 'Document';
      case AttachmentType.classroomNotice:
        return 'Class Notice';
    }
  }

  IconData get icon {
    switch (this) {
      case AttachmentType.image:
        return Icons.image_rounded;
      case AttachmentType.document:
        return Icons.description_rounded;
      case AttachmentType.classroomNotice:
        return Icons.campaign_rounded;
    }
  }

  Color get color {
    switch (this) {
      case AttachmentType.image:
        return AppColors.skyBlueDark;
      case AttachmentType.document:
        return AppColors.lavenderDark;
      case AttachmentType.classroomNotice:
        return AppColors.peachDark;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case AttachmentType.image:
        return SmartNestPalette.active.skyTint;
      case AttachmentType.document:
        return SmartNestPalette.active.lavenderTint;
      case AttachmentType.classroomNotice:
        return SmartNestPalette.active.peachTint;
    }
  }
}

/// Metadata model for bundled demonstration attachments.
/// Conforms to Requirement 7:
/// Provides mock metadata for images, documents, and classroom notices without cloud upload.
class AttachmentMetadata {
  final String id;
  final String fileName;
  final String title;
  final String? description;
  final String fileSizeFormatted;
  final AttachmentType type;
  final String thumbnailEmoji;
  final String mimeType;
  final bool isDemonstration;

  const AttachmentMetadata({
    required this.id,
    required this.fileName,
    required this.title,
    this.description,
    required this.fileSizeFormatted,
    required this.type,
    required this.thumbnailEmoji,
    required this.mimeType,
    this.isDemonstration = true,
  });

  /// Curated sample demonstration attachments bundled with the application.
  static const List<AttachmentMetadata> bundledDemoAttachments = [
    AttachmentMetadata(
      id: 'att_art_01',
      fileName: 'Sensory_Art_Painting.jpg',
      title: 'Sensory Fingerpainting Activity',
      description:
          'Amaya mixing pastel primary colors during morning circle workshop.',
      fileSizeFormatted: '1.4 MB',
      type: AttachmentType.image,
      thumbnailEmoji: '🎨',
      mimeType: 'image/jpeg',
    ),
    AttachmentMetadata(
      id: 'att_block_02',
      fileName: 'Block_Architecture_Project.jpg',
      title: 'Cooperative Block Tower Milestone',
      description: 'Group building milestone photo from Little Explorers afternoon playtime.',
      fileSizeFormatted: '2.1 MB',
      type: AttachmentType.image,
      thumbnailEmoji: '🧱',
      mimeType: 'image/jpeg',
    ),
    AttachmentMetadata(
      id: 'att_doc_01',
      fileName: 'Field_Trip_Permission_Slip.pdf',
      title: 'Botanical Garden Visit Permission Slip',
      description: 'Consent and schedule form for upcoming Thursday botanical nursery excursion.',
      fileSizeFormatted: '320 KB',
      type: AttachmentType.document,
      thumbnailEmoji: '📄',
      mimeType: 'application/pdf',
    ),
    AttachmentMetadata(
      id: 'att_doc_02',
      fileName: 'Weekly_Progress_Summary.pdf',
      title: 'Weekly Learning Milestones Digest',
      description: 'Consolidated weekly notes on speech, sensory play, and fine motor skills.',
      fileSizeFormatted: '540 KB',
      type: AttachmentType.document,
      thumbnailEmoji: '📑',
      mimeType: 'application/pdf',
    ),
    AttachmentMetadata(
      id: 'att_notice_01',
      fileName: 'Water_Play_Clothing_Notice.pdf',
      title: 'Water Play Days & Extra Gear Notice',
      description:
          'Reminder to pack labeled spare swim clothes, sunscreen, and towel.',
      fileSizeFormatted: '280 KB',
      type: AttachmentType.classroomNotice,
      thumbnailEmoji: '🌊',
      mimeType: 'application/pdf',
    ),
    AttachmentMetadata(
      id: 'att_notice_02',
      fileName: 'Nut_Free_Preschool_Policy.pdf',
      title: 'Nut-Free Classroom Guidelines',
      description: 'Preschool-wide policy reminder protecting children with allergen sensitivities.',
      fileSizeFormatted: '190 KB',
      type: AttachmentType.classroomNotice,
      thumbnailEmoji: '🥜',
      mimeType: 'application/pdf',
    ),
  ];
}
