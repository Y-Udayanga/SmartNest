import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/parent/data/dashboard/parent_dashboard_codec.dart';
import 'package:smartnest/features/parent/data/history/parent_history_codec.dart';

void main() {
  final data = <String, dynamic>{
    'nurseryId': 'nursery',
    'studentId': 'child',
    'classroomId': 'room',
    'date': DateTime.utc(2026, 11, 16),
    'status': 'present',
    'arrivalTime': '08:15',
  };
  test(
    'parent home reads the canonical record written by teacher attendance',
    () {
      final record = decodeParentAttendance(
        documentId: 'nursery~room~20261116~child',
        data: data,
        studentId: 'child',
        nurseryId: 'nursery',
        dayKey: '2026-11-16',
      );
      expect(record, isNotNull);
      expect(record!.checkInTime, '08:15');
      expect(
        decodeParentAttendance(
          documentId: 'other~room~20261116~child',
          data: data,
          studentId: 'child',
          nurseryId: 'nursery',
          dayKey: '2026-11-16',
        ),
        isNull,
      );
    },
  );
  test('history retains canonical attendance instead of dropping the teacher record', () {
    final record = decodeParentHistoryAttendance(
      documentId: 'nursery~room~20261116~child',
      data: data,
      studentId: 'child',
      nurseryId: 'nursery',
      range: const ParentHistoryRange(
        startDay: '2026-11-01',
        endDay: '2026-11-30',
      ),
    );
    expect(record, isNotNull);
    expect(record!.checkInTime, '08:15');
  });
}
