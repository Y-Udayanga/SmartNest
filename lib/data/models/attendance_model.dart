enum AttendanceStatus { present, lateArrival, absent, excused }

class AttendanceRecord {
  final String id;
  final String childId;
  final DateTime date;
  final AttendanceStatus status;
  final String? checkInTime;
  final String? checkOutTime;
  final double? morningTemperatureCelsius;
  final String? checkedInBy;
  final String? remarks;

  const AttendanceRecord({
    required this.id,
    required this.childId,
    required this.date,
    required this.status,
    this.checkInTime,
    this.checkOutTime,
    this.morningTemperatureCelsius,
    this.checkedInBy,
    this.remarks,
  });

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
    }
  }
}
