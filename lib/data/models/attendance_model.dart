import 'package:flutter/material.dart';

enum AttendanceStatus { present, lateArrival, absent, excused, unmarked }

class AttendanceRecord {
  final String id;
  final String childId;
  final DateTime date;
  final AttendanceStatus status;
  final String? classroomId;
  final String? checkInTime;
  final String? checkOutTime;
  final double? morningTemperatureCelsius;
  final String? checkedInBy;
  final String? remarks;
  final String? absenceReason;
  final String? teacherNote;

  const AttendanceRecord({
    required this.id,
    required this.childId,
    required this.date,
    required this.status,
    this.classroomId,
    this.checkInTime,
    this.checkOutTime,
    this.morningTemperatureCelsius,
    this.checkedInBy,
    this.remarks,
    this.absenceReason,
    this.teacherNote,
  });

  AttendanceRecord copyWith({
    String? id,
    String? childId,
    DateTime? date,
    AttendanceStatus? status,
    String? classroomId,
    String? checkInTime,
    String? checkOutTime,
    double? morningTemperatureCelsius,
    String? checkedInBy,
    String? remarks,
    String? absenceReason,
    String? teacherNote,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      childId: childId ?? this.childId,
      date: date ?? this.date,
      status: status ?? this.status,
      classroomId: classroomId ?? this.classroomId,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      morningTemperatureCelsius: morningTemperatureCelsius ?? this.morningTemperatureCelsius,
      checkedInBy: checkedInBy ?? this.checkedInBy,
      remarks: remarks ?? this.remarks,
      absenceReason: absenceReason ?? this.absenceReason,
      teacherNote: teacherNote ?? this.teacherNote,
    );
  }

  String get statusLabel {
    switch (status) {
      case AttendanceStatus.present:
        return 'Present';
      case AttendanceStatus.lateArrival:
        return 'Late';
      case AttendanceStatus.absent:
        return 'Absent';
      case AttendanceStatus.excused:
        return 'Excused';
      case AttendanceStatus.unmarked:
        return 'Unmarked';
    }
  }

  IconData get statusIcon {
    switch (status) {
      case AttendanceStatus.present:
        return Icons.check_circle_rounded;
      case AttendanceStatus.lateArrival:
        return Icons.schedule_rounded;
      case AttendanceStatus.absent:
        return Icons.cancel_rounded;
      case AttendanceStatus.excused:
        return Icons.info_rounded;
      case AttendanceStatus.unmarked:
        return Icons.help_outline_rounded;
    }
  }

  Color get statusColor {
    switch (status) {
      case AttendanceStatus.present:
        return const Color(0xFF2E7D32);
      case AttendanceStatus.lateArrival:
        return const Color(0xFFE65100);
      case AttendanceStatus.absent:
        return const Color(0xFFD32F2F);
      case AttendanceStatus.excused:
        return const Color(0xFF0288D1);
      case AttendanceStatus.unmarked:
        return const Color(0xFF64748B);
    }
  }

  Color get statusBgColor {
    switch (status) {
      case AttendanceStatus.present:
        return const Color(0xFFE8F5E9);
      case AttendanceStatus.lateArrival:
        return const Color(0xFFFFF3E0);
      case AttendanceStatus.absent:
        return const Color(0xFFFFEBEE);
      case AttendanceStatus.excused:
        return const Color(0xFFE1F5FE);
      case AttendanceStatus.unmarked:
        return const Color(0xFFF1F5F9);
    }
  }

  Color get statusBorderColor {
    switch (status) {
      case AttendanceStatus.present:
        return const Color(0xFFA5D6A7);
      case AttendanceStatus.lateArrival:
        return const Color(0xFFFFCC80);
      case AttendanceStatus.absent:
        return const Color(0xFFFFCDD2);
      case AttendanceStatus.excused:
        return const Color(0xFF81D4FA);
      case AttendanceStatus.unmarked:
        return const Color(0xFFCBD5E1);
    }
  }
}

class MonthlyAttendanceStats {
  final int totalScheduledDays;
  final int daysPresent;
  final int daysAbsent;
  final int lateArrivals;
  final double attendancePercentage;
  final String comparisonToPreviousMonth;
  final String encouragementMessage;

  const MonthlyAttendanceStats({
    required this.totalScheduledDays,
    required this.daysPresent,
    required this.daysAbsent,
    required this.lateArrivals,
    required this.attendancePercentage,
    required this.comparisonToPreviousMonth,
    required this.encouragementMessage,
  });
}
