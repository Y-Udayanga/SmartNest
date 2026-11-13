import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/child_summary_model.dart';
import '../models/parent_directory_record.dart';

const int parentObservationLimit = 40;
const int parentPassportLimit = 20;
const int parentReportLimit = 8;

const Duration _colomboOffset = Duration(hours: 5, minutes: 30);

/// A published classroom note a parent is allowed to read.
class ParentPublishedNote {
  const ParentPublishedNote({
    required this.id,
    required this.domain,
    required this.levelLabel,
    required this.description,
    required this.observedOn,
  });

  final String id;
  final String domain;
  final String levelLabel;
  final String description;
  final DateTime observedOn;
}

/// A published development report. Private staff notes are not copied here.
class ParentPublishedReport {
  const ParentPublishedReport({
    required this.id,
    required this.positiveObservation,
    required this.skillsToPractice,
    required this.parentGuidance,
    required this.teacherName,
    required this.reportingDate,
    required this.observedOn,
  });

  final String id;
  final String positiveObservation;
  final String skillsToPractice;
  final String parentGuidance;
  final String teacherName;
  final String reportingDate;
  final DateTime observedOn;
}

/// Published observation for this child. Drafts and private notes are dropped.
ParentPublishedNote? decodeParentObservation({
  required String id,
  required Map<String, dynamic> data,
  required String studentId,
  required String nurseryId,
  required String classroomId,
}) {
  if (!_publishedChild(
    data,
    studentId: studentId,
    nurseryId: nurseryId,
    classroomId: classroomId,
    reviewField: 'reviewStatus',
  )) {
    return null;
  }
  final description = _parentText(data);
  final categories = readStringList(data['categories']);
  final domain = parentSummaryDomain(
    readOptionalString(data['domain']) ??
        (categories.isEmpty ? '' : categories.first),
  );
  final level = _level(data['indicator']);
  final observedOn = _day(data['observedAt'] ?? data['date']);
  if (description == null ||
      domain == null ||
      level == null ||
      observedOn == null) {
    return null;
  }
  return ParentPublishedNote(
    id: id.trim(),
    domain: domain,
    levelLabel: level,
    description: description,
    observedOn: observedOn,
  );
}

/// Published growth-passport keepsake. Unpublished entries are dropped.
ParentPublishedNote? decodeParentPassport({
  required String id,
  required Map<String, dynamic> data,
  required String studentId,
  required String nurseryId,
}) {
  if (readOptionalString(data['publicationStatus']) != 'published') return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  if (readOptionalString(data['studentId']) != studentId.trim()) return null;
  if (data['isDraft'] == true ||
      readOptionalString(data['visibility']) == 'private') {
    return null;
  }
  final description =
      readOptionalString(data['parentVisibleSummary']) ??
      readOptionalString(data['description']);
  final domain = parentSummaryDomain(
    readOptionalString(data['category']) ??
        readOptionalString(data['domain']) ??
        '',
  );
  final observedOn = _day(data['date'] ?? data['publishedAt']);
  if (description == null || domain == null || observedOn == null) return null;
  return ParentPublishedNote(
    id: id.trim(),
    domain: domain,
    levelLabel: _level(data['indicator']) ?? 'Exploring',
    description: description,
    observedOn: observedOn,
  );
}

ParentPublishedReport? decodeParentDevelopmentReport({
  required String id,
  required Map<String, dynamic> data,
  required String studentId,
  required String nurseryId,
}) {
  if (readOptionalString(data['publicationStatus']) != 'published') return null;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return null;
  if (readOptionalString(data['studentId']) != studentId.trim()) return null;
  if (data['isDraft'] == true ||
      readOptionalString(data['visibility']) == 'private') {
    return null;
  }
  final summary = readOptionalString(data['parentVisibleSummary']);
  final observedOn = _day(data['publishedAt'] ?? data['month']);
  if (summary == null || observedOn == null) return null;
  return ParentPublishedReport(
    id: id.trim(),
    positiveObservation: summary,
    skillsToPractice:
        readOptionalString(data['skillsToPractice']) ??
        'No published practice note.',
    parentGuidance:
        readOptionalString(data['parentGuidance']) ??
        'No published home guidance.',
    teacherName: readOptionalString(data['teacherName']) ?? 'Nursery educator',
    reportingDate:
        readOptionalString(data['reportingDate']) ?? _monthLabel(observedOn),
    observedOn: observedOn,
  );
}

/// Maps a development-domain label onto the parent summary domains.
String? parentSummaryDomain(String raw) {
  final value = raw.trim().toLowerCase();
  if (value.isEmpty) return null;
  if (value.contains('communicat') || value.contains('language')) {
    return 'Communication';
  }
  if (value.contains('creativ') || value.contains('imagin')) {
    return 'Creativity';
  }
  if (value.contains('social') || value.contains('emotion')) {
    return 'Social Interaction';
  }
  if (value.contains('motor') || value.contains('physical')) {
    return 'Motor Skills';
  }
  if (value.contains('numer') ||
      value.contains('literac') ||
      value.contains('math')) {
    return 'Early Numeracy';
  }
  if (value.contains('cognit') || value.contains('problem')) {
    return 'Problem-Solving';
  }
  return null;
}

List<DevelopmentMilestone> parentSummaryMilestones(
  List<ParentPublishedNote> notes, {
  required String period,
  DateTime? now,
}) {
  final clock = _colomboDate(now ?? DateTime.now().toUtc());
  final visible = notes.where(
    (note) => parentSummaryInPeriod(note.observedOn, period, clock),
  );
  final latest = <String, ParentPublishedNote>{};
  for (final note in visible) {
    final current = latest[note.domain];
    if (current == null || note.observedOn.isAfter(current.observedOn)) {
      latest[note.domain] = note;
    }
  }
  final domains = latest.keys.toList()..sort();
  return [for (final domain in domains) _milestone(latest[domain]!)];
}

TeacherJourneyFeedback parentSummaryFeedback(
  List<ParentPublishedReport> reports, {
  required String period,
  DateTime? now,
}) {
  final clock = _colomboDate(now ?? DateTime.now().toUtc());
  final visible =
      reports
          .where(
            (report) => parentSummaryInPeriod(report.observedOn, period, clock),
          )
          .toList()
        ..sort((a, b) => b.observedOn.compareTo(a.observedOn));
  if (visible.isEmpty) {
    return TeacherJourneyFeedback(
      teacherName: 'Nursery educator',
      reportingDate: period,
      positiveObservation: 'No published teacher note for this period.',
      skillsToPractice: 'No published practice note.',
      parentGuidance: 'No published home guidance.',
    );
  }
  final report = visible.first;
  return TeacherJourneyFeedback(
    teacherName: report.teacherName,
    reportingDate: report.reportingDate,
    positiveObservation: report.positiveObservation,
    skillsToPractice: report.skillsToPractice,
    parentGuidance: report.parentGuidance,
  );
}

bool parentSummaryInPeriod(DateTime day, String period, DateTime today) {
  final date = DateTime(day.year, day.month, day.day);
  final clock = DateTime(today.year, today.month, today.day);
  if (period == 'This Week') {
    final monday = clock.subtract(Duration(days: clock.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    return !date.isBefore(monday) && !date.isAfter(sunday);
  }
  if (period == 'Previous Month') {
    final previous = DateTime(clock.year, clock.month - 1, 1);
    return date.year == previous.year && date.month == previous.month;
  }
  return date.year == clock.year && date.month == clock.month;
}

bool _publishedChild(
  Map<String, dynamic> data, {
  required String studentId,
  required String nurseryId,
  required String classroomId,
  required String reviewField,
}) {
  if (readOptionalString(data[reviewField]) != 'published') return false;
  if (readOptionalString(data['nurseryId']) != nurseryId.trim()) return false;
  if (readOptionalString(data['studentId']) != studentId.trim()) return false;
  if (data['isDraft'] == true) return false;
  if (readOptionalString(data['visibility']) == 'private') return false;
  if (data['isParentVisible'] == false) return false;
  final classId = readOptionalString(data['classId']);
  if (classId != null &&
      classroomId.trim().isNotEmpty &&
      classId != classroomId.trim()) {
    return false;
  }
  return true;
}

String? _parentText(Map<String, dynamic> data) {
  return readOptionalString(data['parentVisibleSummary']) ??
      readOptionalString(data['observationNotes']) ??
      readOptionalString(data['learningMilestone']);
}

String? _level(dynamic raw) {
  final value = readOptionalString(raw)?.toLowerCase().replaceAll(' ', '');
  switch (value) {
    case 'exploring':
      return 'Exploring';
    case 'practicing':
      return 'Practicing';
    case 'showingconfidence':
      return 'Showing Confidence';
    default:
      return null;
  }
}

DevelopmentMilestone _milestone(ParentPublishedNote note) {
  final style = _domainStyle(note.domain);
  return DevelopmentMilestone(
    domain: note.domain,
    levelLabel: note.levelLabel,
    description: note.description,
    icon: style.$1,
    progressRatio: switch (note.levelLabel) {
      'Showing Confidence' => 0.9,
      'Practicing' => 0.65,
      _ => 0.4,
    },
    themeColor: style.$2,
  );
}

(IconData, Color) _domainStyle(String domain) {
  switch (domain) {
    case 'Communication':
      return (Icons.chat_bubble_rounded, AppColors.skyBlueDark);
    case 'Creativity':
      return (Icons.palette_rounded, AppColors.peachDark);
    case 'Social Interaction':
      return (Icons.groups_rounded, AppColors.lavenderDark);
    case 'Motor Skills':
      return (Icons.directions_run_rounded, AppColors.mintGreenDark);
    case 'Early Numeracy':
      return (Icons.pin_rounded, AppColors.peachDark);
    default:
      return (Icons.extension_rounded, AppColors.skyBlueDark);
  }
}

DateTime? _day(dynamic raw) {
  if (raw is String) {
    final value = raw.trim();
    final month = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(value);
    if (month != null) {
      return DateTime(
        int.parse(month.group(1)!),
        int.parse(month.group(2)!),
        1,
      );
    }
    final day = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (day != null) {
      return DateTime(
        int.parse(day.group(1)!),
        int.parse(day.group(2)!),
        int.parse(day.group(3)!),
      );
    }
  }
  final instant = raw is DateTime
      ? raw.toUtc()
      : raw is String
      ? DateTime.tryParse(raw.trim())?.toUtc()
      : null;
  if (instant == null) return null;
  return _colomboDate(instant);
}

DateTime _colomboDate(DateTime instant) {
  final shifted = instant.toUtc().add(_colomboOffset);
  return DateTime(shifted.year, shifted.month, shifted.day);
}

String _monthLabel(DateTime day) {
  const labels = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${labels[day.month - 1]} ${day.year}';
}
