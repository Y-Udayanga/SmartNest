import 'package:flutter/material.dart';
import '../models/child_model.dart';
import '../models/attendance_model.dart';
import '../models/teacher_model.dart';
import '../models/classroom_model.dart';
import '../models/teacher_task_model.dart';
import '../models/classroom_schedule_model.dart';
import '../models/child_observation_model.dart';
import '../models/lesson_plan_model.dart';
import '../models/teacher_monthly_report_model.dart';
import '../models/activity_model.dart';
import '../models/classroom_activity_model.dart';
import '../../core/theme/app_colors.dart';
import '../../features/auth/data/models/user_profile_model.dart';
import '../../features/auth/data/models/user_role.dart';

class TeacherNotificationItem {
  final String id;
  final String title;
  final String message;
  final String time;
  final IconData icon;
  final Color iconColor;
  bool isRead;

  TeacherNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.icon,
    required this.iconColor,
    this.isRead = false,
  });
}

class MockTeacherRepository extends ChangeNotifier {
  static final MockTeacherRepository instance = MockTeacherRepository._internal();
  MockTeacherRepository._internal() {
    _initializeAttendance();
  }

  // Teacher Profile
  final TeacherModel teacher = const TeacherModel(
    id: 'teacher_1',
    name: 'Nethmi Perera',
    title: 'Ms. Nethmi Perera',
    nurseryName: 'SmartNest Preschool',
    primaryClassId: 'class_1',
    primaryClassName: 'Little Explorers',
    assignedClassIds: ['class_1', 'class_2'],
    avatarEmoji: '👩‍🏫',
    email: 'nethmi.perera@smartnest.lk',
    phone: '+94 71 889 2341',
    bio: 'Lead Teacher for Little Explorers. Certified in Early Childhood Montessori & Reggio Emilia approaches.',
    yearsOfExperience: 6,
  );

  // Available Classrooms
  final List<ClassroomModel> classrooms = const [
    ClassroomModel(
      id: 'class_1',
      name: 'Little Explorers',
      ageGroup: '3 - 4 Years',
      roomNumber: 'Room 102',
      totalCapacity: 25,
      leadTeacherId: 'teacher_1',
      leadTeacherName: 'Ms. Nethmi Perera',
      assistantTeacherName: 'Ms. Kavindi Silva',
      emoji: '🌱',
      description: 'Hands-on sensory development, early phonics, and cooperative social play.',
    ),
    ClassroomModel(
      id: 'class_2',
      name: 'Tiny Sprouts',
      ageGroup: '2 - 3 Years',
      roomNumber: 'Room 101',
      totalCapacity: 16,
      leadTeacherId: 'teacher_2',
      leadTeacherName: 'Ms. Sarah Fernando',
      assistantTeacherName: 'Ms. Dilani Senanayake',
      emoji: '🌿',
      description: 'Gentle sensory exploration, motor milestones, and emotional grounding.',
    ),
    ClassroomModel(
      id: 'class_3',
      name: 'Sunshine Room',
      ageGroup: '4 - 5 Years',
      roomNumber: 'Room 103',
      totalCapacity: 20,
      leadTeacherId: 'teacher_3',
      leadTeacherName: 'Mr. Roshan Wickrama',
      assistantTeacherName: 'Ms. Anoma Rathnayake',
      emoji: '☀️',
      description: 'School readiness, foundational numeracy, and expressive project arts.',
    ),
  ];

  late String selectedClassId = classrooms.first.id;

  String? selectedStudentId;

  void setSelectedStudent(String? id) {
    selectedStudentId = id;
    notifyListeners();
  }

  ClassroomModel get currentClassroom =>
      classrooms.firstWhere((c) => c.id == selectedClassId, orElse: () => classrooms.first);

  List<ClassroomModel> get assignedClassrooms =>
      classrooms.where((c) => teacher.assignedClassIds.contains(c.id)).toList();

  Set<String> classroomIdsFor(UserProfileModel user) {
    final names = switch (user.role) {
      UserRole.parent => {
        for (final child in allStudents)
          if (user.linkedChildren.contains(child.id) ||
              user.linkedChildren.contains(child.name))
            child.className,
      },
      UserRole.teacher => {user.assignedClassroom},
      UserRole.admin => <String?>{},
    };
    return {
      for (final classroom in classrooms)
        if (names.contains(classroom.name)) classroom.id,
    };
  }

  void selectClassroom(String classId) {
    if (selectedClassId != classId) {
      selectedClassId = classId;
      _initializeAttendance();
      notifyListeners();
    }
  }

  // 24 Students in Little Explorers (reusing ChildModel)
  final List<ChildModel> allStudents = const [
    // Little Explorers (24 students)
    ChildModel(
      id: 'child_1',
      name: 'Amaya Perera',
      age: 4,
      birthDate: 'May 14, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'A+',
      allergies: ['Peanut sensitivity (mild)'],
      emergencyContact: '+94 77 123 4567',
      parentName: 'Mr. & Mrs. Perera',
    ),
    ChildModel(
      id: 'child_3',
      name: 'Liam Fernando',
      age: 4,
      birthDate: 'August 12, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'B+',
      allergies: ['None'],
      emergencyContact: '+94 77 234 5678',
      parentName: 'Dr. Fernando',
    ),
    ChildModel(
      id: 'child_4',
      name: 'Chloe De Silva',
      age: 3,
      birthDate: 'November 3, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'O+',
      allergies: ['Dairy intolerance'],
      emergencyContact: '+94 77 345 6789',
      parentName: 'Mrs. De Silva',
    ),
    ChildModel(
      id: 'child_5',
      name: 'Ethan Jayawardena',
      age: 4,
      birthDate: 'January 28, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'AB+',
      allergies: ['None'],
      emergencyContact: '+94 77 456 7890',
      parentName: 'Mr. Jayawardena',
    ),
    ChildModel(
      id: 'child_6',
      name: 'Sophia Wijesinghe',
      age: 4,
      birthDate: 'February 19, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'A+',
      allergies: ['None'],
      emergencyContact: '+94 77 567 8901',
      parentName: 'Mrs. Wijesinghe',
    ),
    ChildModel(
      id: 'child_7',
      name: 'Noah Senanayake',
      age: 3,
      birthDate: 'October 15, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'O-',
      allergies: ['Pollen asthma'],
      emergencyContact: '+94 77 678 9012',
      parentName: 'Mr. Senanayake',
    ),
    ChildModel(
      id: 'child_8',
      name: 'Mia Wickramasinghe',
      age: 4,
      birthDate: 'April 2, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'B-',
      allergies: ['None'],
      emergencyContact: '+94 77 789 0123',
      parentName: 'Mr. & Mrs. Wickramasinghe',
    ),
    ChildModel(
      id: 'child_9',
      name: 'Lucas Gunasekara',
      age: 3,
      birthDate: 'December 9, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'A+',
      allergies: ['None'],
      emergencyContact: '+94 77 890 1234',
      parentName: 'Mrs. Gunasekara',
    ),
    ChildModel(
      id: 'child_10',
      name: 'Ava Mendis',
      age: 4,
      birthDate: 'March 11, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'O+',
      allergies: ['Egg allergy'],
      emergencyContact: '+94 77 901 2345',
      parentName: 'Mr. Mendis',
    ),
    ChildModel(
      id: 'child_11',
      name: 'Oliver Bandara',
      age: 4,
      birthDate: 'July 5, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'B+',
      allergies: ['None'],
      emergencyContact: '+94 76 112 2334',
      parentName: 'Dr. Bandara',
    ),
    ChildModel(
      id: 'child_12',
      name: 'Emma Ratnayake',
      age: 3,
      birthDate: 'September 22, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'A+',
      allergies: ['None'],
      emergencyContact: '+94 76 223 3445',
      parentName: 'Mrs. Ratnayake',
    ),
    ChildModel(
      id: 'child_13',
      name: 'Benjamin Peiris',
      age: 4,
      birthDate: 'June 30, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'O+',
      allergies: ['None'],
      emergencyContact: '+94 76 334 4556',
      parentName: 'Mr. Peiris',
    ),
    ChildModel(
      id: 'child_14',
      name: 'Isabella Karunaratne',
      age: 4,
      birthDate: 'May 19, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'AB+',
      allergies: ['None'],
      emergencyContact: '+94 76 445 5667',
      parentName: 'Mr. Karunaratne',
    ),
    ChildModel(
      id: 'child_15',
      name: 'Mason Dias',
      age: 3,
      birthDate: 'November 14, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'B+',
      allergies: ['None'],
      emergencyContact: '+94 76 556 6778',
      parentName: 'Mrs. Dias',
    ),
    ChildModel(
      id: 'child_16',
      name: 'Harper Jayasuriya',
      age: 4,
      birthDate: 'January 10, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'A-',
      allergies: ['None'],
      emergencyContact: '+94 76 667 7889',
      parentName: 'Mr. Jayasuriya',
    ),
    ChildModel(
      id: 'child_17',
      name: 'Elijah Cooray',
      age: 4,
      birthDate: 'August 24, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'O+',
      allergies: ['None'],
      emergencyContact: '+94 76 778 8990',
      parentName: 'Dr. Cooray',
    ),
    ChildModel(
      id: 'child_18',
      name: 'Evelyn Alwis',
      age: 3,
      birthDate: 'December 3, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'B+',
      allergies: ['None'],
      emergencyContact: '+94 76 889 9001',
      parentName: 'Mrs. Alwis',
    ),
    ChildModel(
      id: 'child_19',
      name: 'James Abeysekera',
      age: 4,
      birthDate: 'February 8, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'A+',
      allergies: ['None'],
      emergencyContact: '+94 71 123 4455',
      parentName: 'Mr. Abeysekera',
    ),
    ChildModel(
      id: 'child_20',
      name: 'Charlotte Rodrigo',
      age: 4,
      birthDate: 'March 27, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'O+',
      allergies: ['None'],
      emergencyContact: '+94 71 234 5566',
      parentName: 'Mrs. Rodrigo',
    ),
    ChildModel(
      id: 'child_21',
      name: 'Alexander Dissanayake',
      age: 4,
      birthDate: 'June 17, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'AB-',
      allergies: ['None'],
      emergencyContact: '+94 71 345 6677',
      parentName: 'Mr. Dissanayake',
    ),
    ChildModel(
      id: 'child_22',
      name: 'Amelia Samaraweera',
      age: 3,
      birthDate: 'November 29, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'B+',
      allergies: ['None'],
      emergencyContact: '+94 71 456 7788',
      parentName: 'Mrs. Samaraweera',
    ),
    ChildModel(
      id: 'child_23',
      name: 'Henry Fonseka',
      age: 4,
      birthDate: 'April 18, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'O+',
      allergies: ['None'],
      emergencyContact: '+94 71 567 8899',
      parentName: 'Mr. Fonseka',
    ),
    ChildModel(
      id: 'child_24',
      name: 'Ella Weerasinghe',
      age: 3,
      birthDate: 'September 1, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'A+',
      allergies: ['None'],
      emergencyContact: '+94 71 678 9900',
      parentName: 'Mrs. Weerasinghe',
    ),
    ChildModel(
      id: 'child_25',
      name: 'Daniel Pathirana',
      age: 4,
      birthDate: 'July 14, 2022',
      className: 'Little Explorers',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'B-',
      allergies: ['None'],
      emergencyContact: '+94 71 789 0011',
      parentName: 'Mr. Pathirana',
    ),

    // Tiny Sprouts (7 Students)
    ChildModel(
      id: 'child_2',
      name: 'Kael Perera',
      age: 2,
      birthDate: 'November 20, 2023',
      className: 'Tiny Sprouts',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'O+',
      allergies: ['None'],
      emergencyContact: '+94 77 123 4567',
      parentName: 'Mr. & Mrs. Perera',
    ),
    ChildModel(
      id: 'child_26',
      name: 'Aarav Jayasuriya',
      age: 2,
      birthDate: 'October 14, 2023',
      className: 'Tiny Sprouts',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'A+',
      allergies: ['None'],
      emergencyContact: '+94 77 912 3456',
      parentName: 'Mr. Jayasuriya',
    ),
    ChildModel(
      id: 'child_27',
      name: 'Maya De Mel',
      age: 2,
      birthDate: 'December 2, 2023',
      className: 'Tiny Sprouts',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'B+',
      allergies: ['Lactose sensitivity'],
      emergencyContact: '+94 77 823 4567',
      parentName: 'Mrs. De Mel',
    ),
    ChildModel(
      id: 'child_28',
      name: 'Leo Wickramatunga',
      age: 3,
      birthDate: 'January 18, 2023',
      className: 'Tiny Sprouts',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'AB+',
      allergies: ['None'],
      emergencyContact: '+94 77 734 5678',
      parentName: 'Dr. Wickramatunga',
    ),
    ChildModel(
      id: 'child_29',
      name: 'Tara Abeywardena',
      age: 2,
      birthDate: 'August 9, 2023',
      className: 'Tiny Sprouts',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'O-',
      allergies: ['None'],
      emergencyContact: '+94 77 645 6789',
      parentName: 'Mr. & Mrs. Abeywardena',
    ),
    ChildModel(
      id: 'child_30',
      name: 'Kenzo Silva',
      age: 3,
      birthDate: 'March 25, 2023',
      className: 'Tiny Sprouts',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👦',
      bloodGroup: 'A-',
      allergies: ['None'],
      emergencyContact: '+94 77 556 7890',
      parentName: 'Mrs. Silva',
    ),
    ChildModel(
      id: 'child_31',
      name: 'Zoe Fernando',
      age: 2,
      birthDate: 'May 11, 2023',
      className: 'Tiny Sprouts',
      teacherName: 'Ms. Nethmi',
      nurseryName: 'SmartNest Preschool',
      avatarEmoji: '👧',
      bloodGroup: 'O+',
      allergies: ['None'],
      emergencyContact: '+94 77 467 8901',
      parentName: 'Mr. Fernando',
    ),
  ];

  List<ChildModel> get currentStudents =>
      allStudents.where((s) => s.className == currentClassroom.name).toList();

  // Today's Attendance State: Map<studentId, AttendanceRecord>
  final Map<String, AttendanceRecord> _todayAttendance = {};

  void _initializeAttendance() {
    _todayAttendance.clear();
    final students = currentStudents;
    final now = DateTime.now();

    for (int i = 0; i < students.length; i++) {
      final s = students[i];
      AttendanceStatus status;
      String? checkInTime;
      double? temp;
      String? checkedInBy;
      String? absenceReason;
      String? teacherNote;

      if (selectedClassId == 'class_1') {
        // Little Explorers (24 students)
        if (i == 1) {
          // Liam Fernando: Absent (flu)
          status = AttendanceStatus.absent;
          absenceReason = 'Mild viral fever (notified by parent)';
          teacherNote = 'Mom called at 7:45 AM. Resting at home.';
        } else if (i == 2) {
          // Chloe De Silva: Absent (travel)
          status = AttendanceStatus.absent;
          absenceReason = 'Family travel to Kandy';
          teacherNote = 'Planned leave until Friday.';
        } else if (i == 3) {
          // Ethan Jayawardena: Late
          status = AttendanceStatus.lateArrival;
          checkInTime = '9:10 AM';
          temp = 36.7;
          checkedInBy = 'Ms. Nethmi';
          teacherNote = 'Heavy traffic delay on Galle Road.';
        } else {
          // Present (21 students)
          status = AttendanceStatus.present;
          final hour = 8;
          final min = 10 + (i % 25);
          checkInTime = '$hour:${min.toString().padLeft(2, '0')} AM';
          temp = 36.4 + ((i % 4) * 0.1);
          checkedInBy = 'Ms. Nethmi';
          teacherNote = (i == 0)
              ? 'Amaya entered happily carrying her storybook.'
              : 'Arrived energetic and greeted teachers.';
        }
      } else {
        // Tiny Sprouts (7 students): 4 Present, 1 Absent, 1 Late, 1 Unmarked
        if (i == 2) {
          status = AttendanceStatus.absent;
          absenceReason = 'Parent reported mild fever';
          teacherNote = 'Resting at home today.';
        } else if (i == 3) {
          status = AttendanceStatus.lateArrival;
          checkInTime = '9:15 AM';
          temp = 36.6;
          checkedInBy = 'Ms. Nethmi';
          teacherNote = 'Doctor appointment in morning.';
        } else if (i == 6) {
          // Zoe Fernando: Unmarked
          status = AttendanceStatus.unmarked;
          teacherNote = 'Awaiting check-in roll call.';
        } else {
          status = AttendanceStatus.present;
          checkInTime = '8:25 AM';
          temp = 36.5;
          checkedInBy = 'Ms. Nethmi';
          teacherNote = 'Attending morning toddler circle.';
        }
      }

      _todayAttendance[s.id] = AttendanceRecord(
        id: 'att_today_${s.id}',
        childId: s.id,
        classroomId: selectedClassId,
        date: now,
        status: status,
        checkInTime: checkInTime,
        morningTemperatureCelsius: temp,
        checkedInBy: checkedInBy,
        absenceReason: absenceReason,
        teacherNote: teacherNote,
      );
    }
  }

  final Map<String, Map<String, AttendanceRecord>> _attendanceByDate = {};

  String _formatDateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Map<String, AttendanceRecord> getAttendanceForDate(DateTime date) {
    final now = DateTime.now();
    final key = _formatDateKey(date);

    if (isSameDay(date, now)) {
      return Map<String, AttendanceRecord>.from(_todayAttendance);
    }

    if (_attendanceByDate.containsKey(key)) {
      return Map<String, AttendanceRecord>.from(_attendanceByDate[key]!);
    }

    // Generate consistent mock history for past dates
    final pastRecords = <String, AttendanceRecord>{};
    final students = currentStudents;
    for (int i = 0; i < students.length; i++) {
      final s = students[i];
      final daySeed = (date.day * 7 + i) % 15;
      AttendanceStatus status;
      String? checkInTime;
      double? temp;
      String? reason;
      String? note;

      if (daySeed == 3) {
        status = AttendanceStatus.absent;
        reason = 'Parent requested rest day';
        note = 'Informed via phone call.';
      } else if (daySeed == 7) {
        status = AttendanceStatus.lateArrival;
        checkInTime = '9:10 AM';
        temp = 36.6;
        note = 'Traffic delay.';
      } else {
        status = AttendanceStatus.present;
        checkInTime = '8:${(15 + (i % 20)).toString().padLeft(2, '0')} AM';
        temp = 36.4 + ((i % 4) * 0.1);
        note = 'Participated well in circle time.';
      }

      pastRecords[s.id] = AttendanceRecord(
        id: 'att_${key}_${s.id}',
        childId: s.id,
        classroomId: selectedClassId,
        date: date,
        status: status,
        checkInTime: checkInTime,
        morningTemperatureCelsius: temp,
        absenceReason: reason,
        teacherNote: note,
        checkedInBy: teacher.title,
      );
    }

    _attendanceByDate[key] = pastRecords;
    return Map<String, AttendanceRecord>.from(pastRecords);
  }

  void saveAttendanceForDate(DateTime date, Map<String, AttendanceRecord> records) {
    final key = _formatDateKey(date);
    _attendanceByDate[key] = Map<String, AttendanceRecord>.from(records);

    if (isSameDay(date, DateTime.now())) {
      _todayAttendance.clear();
      _todayAttendance.addAll(records);
    }
    notifyListeners();
  }

  bool hasSavedAttendanceForDate(DateTime date) =>
      _attendanceByDate.containsKey(_formatDateKey(date));

  // Attendance metrics
  int get totalStudentsCount => currentStudents.length;

  int get presentCount => _todayAttendance.values
      .where((a) => a.status == AttendanceStatus.present)
      .length;

  int get absentCount => _todayAttendance.values
      .where((a) => a.status == AttendanceStatus.absent)
      .length;

  int get lateCount => _todayAttendance.values
      .where((a) => a.status == AttendanceStatus.lateArrival)
      .length;

  int get unmarkedCount => _todayAttendance.values
      .where((a) => a.status == AttendanceStatus.unmarked)
      .length;

  double get attendancePercentage {
    if (totalStudentsCount == 0) return 0;
    // Present + Late count towards attended
    final attended = presentCount + lateCount;
    return (attended / totalStudentsCount) * 100.0;
  }

  AttendanceRecord? getStudentAttendance(String studentId) {
    return _todayAttendance[studentId];
  }

  void updateStudentAttendance(
    String studentId,
    AttendanceStatus status, {
    String? checkInTime,
    double? temp,
    String? teacherNote,
    String? reason,
  }) {
    final existing = _todayAttendance[studentId];
    if (existing != null) {
      _todayAttendance[studentId] = existing.copyWith(
        status: status,
        checkInTime: checkInTime ?? (status == AttendanceStatus.present ? '8:20 AM' : null),
        morningTemperatureCelsius: temp ?? (status == AttendanceStatus.present ? 36.5 : null),
        teacherNote: teacherNote,
        absenceReason: reason,
        checkedInBy: teacher.title,
      );
    } else {
      _todayAttendance[studentId] = AttendanceRecord(
        id: 'att_today_$studentId',
        childId: studentId,
        date: DateTime.now(),
        status: status,
        checkInTime: checkInTime,
        morningTemperatureCelsius: temp,
        teacherNote: teacherNote,
        absenceReason: reason,
        checkedInBy: teacher.title,
      );
    }
    notifyListeners();
  }

  void markAllPresent() {
    for (final s in currentStudents) {
      final existing = _todayAttendance[s.id];
      if (existing == null || existing.status == AttendanceStatus.unmarked || existing.status == AttendanceStatus.absent) {
        _todayAttendance[s.id] = AttendanceRecord(
          id: 'att_today_${s.id}',
          childId: s.id,
          date: DateTime.now(),
          status: AttendanceStatus.present,
          checkInTime: '8:25 AM',
          morningTemperatureCelsius: 36.5,
          checkedInBy: teacher.title,
          teacherNote: 'Marked present via batch action.',
        );
      }
    }
    notifyListeners();
  }

  // Today's Class Schedule
  final List<ClassroomScheduleModel> todaySchedule = [
    const ClassroomScheduleModel(
      id: 'sch_1',
      title: 'Morning Circle',
      timeRange: '8:30 AM – 9:00 AM',
      category: 'Social & Welcome',
      status: ScheduleStatus.completed,
      location: 'Circle Carpet Area',
      description: 'Morning greeting song, emotional weather check-in, and welcome circle.',
      icon: Icons.wb_sunny_rounded,
      illustrationEmoji: '☀️',
      categoryColor: Color(0xFF2B8C52),
    ),
    const ClassroomScheduleModel(
      id: 'sch_2',
      title: 'Alphabet Learning',
      timeRange: '9:00 AM – 9:45 AM',
      category: 'Early Literacy',
      status: ScheduleStatus.completed,
      location: 'Phonics Activity Corner',
      description: 'Interactive letter tracing cards and phonics sound-matching game.',
      icon: Icons.spellcheck_rounded,
      illustrationEmoji: '🔤',
      categoryColor: Color(0xFF2B7EC9),
    ),
    const ClassroomScheduleModel(
      id: 'sch_3',
      title: 'Snack Break',
      timeRange: '9:45 AM – 10:15 AM',
      category: 'Nutrition & Hygiene',
      status: ScheduleStatus.completed,
      location: 'Dining Hall',
      description: 'Hand washing routine, fruit slices, and fresh warm milk.',
      icon: Icons.lunch_dining_rounded,
      illustrationEmoji: '🍎',
      categoryColor: Color(0xFFD96B43),
    ),
    const ClassroomScheduleModel(
      id: 'sch_4',
      title: 'Outdoor Play',
      timeRange: '10:15 AM – 11:00 AM',
      category: 'Gross Motor Skills',
      status: ScheduleStatus.inProgress,
      location: 'Garden Lawn Playground',
      description: 'Wooden balance beams, sensory sandbox, and group tricycle relay.',
      icon: Icons.park_rounded,
      illustrationEmoji: '🏃',
      categoryColor: Color(0xFF6B48B8),
    ),
    const ClassroomScheduleModel(
      id: 'sch_5',
      title: 'Creative Arts',
      timeRange: '11:00 AM – 11:45 AM',
      category: 'Artistic Expression',
      status: ScheduleStatus.upcoming,
      location: 'Art Easel Tables',
      description: 'Leaf stamping, color blending with water-based pastels, and finger painting.',
      icon: Icons.palette_rounded,
      illustrationEmoji: '🎨',
      categoryColor: Color(0xFFC78C1E),
    ),
    const ClassroomScheduleModel(
      id: 'sch_6',
      title: 'Story Time',
      timeRange: '11:45 AM – 12:30 PM',
      category: 'Language & Reflection',
      status: ScheduleStatus.upcoming,
      location: 'Cozy Reading Nook',
      description: 'Reading "The Very Hungry Caterpillar" with dramatic puppets & Q&A.',
      icon: Icons.auto_stories_rounded,
      illustrationEmoji: '📖',
      categoryColor: Color(0xFF2B7EC9),
    ),
  ];

  // Pending Teacher Tasks
  final List<TeacherTaskModel> tasks = [
    const TeacherTaskModel(
      id: 'task_1',
      title: 'Complete Morning Attendance',
      subtitle: '21 present, 2 absent, 1 late recorded',
      category: 'Attendance',
      dueTime: '9:00 AM',
      isCompleted: true,
      priority: TaskPriority.high,
      actionLabel: 'Review Register',
      targetRoute: 'attendance',
      icon: Icons.how_to_reg_rounded,
    ),
    const TeacherTaskModel(
      id: 'task_2',
      title: 'Record Daily Activity Highlights',
      subtitle: 'Log outdoor play balance milestone & photos',
      category: 'Daily Log',
      dueTime: '11:30 AM',
      isCompleted: false,
      priority: TaskPriority.medium,
      actionLabel: 'Record Activity',
      targetRoute: 'activity',
      icon: Icons.add_circle_outline_rounded,
    ),
    const TeacherTaskModel(
      id: 'task_3',
      title: 'Add Child Observations (3 Students)',
      subtitle: 'Amaya, Noah, & Ethan need monthly milestones',
      category: 'Development',
      dueTime: '2:00 PM',
      isCompleted: false,
      priority: TaskPriority.medium,
      actionLabel: 'New Observation',
      targetRoute: 'observation',
      icon: Icons.visibility_rounded,
    ),
    const TeacherTaskModel(
      id: 'task_4',
      title: 'Review Next Week\'s Lesson Plan',
      subtitle: 'Theme: "Ocean Creatures & Water Exploration"',
      category: 'Curriculum',
      dueTime: '4:00 PM',
      isCompleted: false,
      priority: TaskPriority.normal,
      actionLabel: 'Review Plans',
      targetRoute: 'plans',
      icon: Icons.menu_book_rounded,
    ),
  ];

  void toggleTask(String taskId) {
    final index = tasks.indexWhere((t) => t.id == taskId);
    if (index != -1) {
      tasks[index] = tasks[index].copyWith(isCompleted: !tasks[index].isCompleted);
      notifyListeners();
    }
  }

  int get pendingTasksCount => tasks.where((t) => !t.isCompleted).length;

  // AI-Inspired Demonstration Suggestions
  String currentTeachingInsight =
      'Your class has enjoyed creative activities this week. Consider including a group art activity in your next lesson to encourage teamwork and color discovery.';

  void updateTeachingInsight(String newInsight) {
    currentTeachingInsight = newInsight;
    notifyListeners();
  }

  // Child Observations
  final List<ChildObservationModel> observations = [
    ChildObservationModel(
      id: 'obs_1',
      studentId: 'child_1',
      studentName: 'Amaya Perera',
      studentAvatar: '👧',
      date: DateTime.now().subtract(const Duration(hours: 3)),
      domain: 'Fine Motor Activities',
      title: 'Leaf Tracing & Sharing Glitter',
      description:
          'Demonstrated excellent pencil grip while tracing leaf contours and shared craft materials cooperatively.',
      observationNotes:
          'Amaya demonstrated excellent pencil control while tracing leaf contours. She took turns sharing glitter tubes with Oliver without prompting.',
      aiSuggestedSummary:
          'Demonstrated advanced fine motor pincer grasp and proactive prosocial sharing behavior in small group arts.',
      isParentVisible: true,
      indicator: LearningObservationIndicator.showingConfidence,
      categories: const ['Fine Motor Activities', 'Creative Expression', 'Social Interaction'],
      tags: const ['Fine Motor', 'Prosocial Behavior', 'Art Expression'],
      learningMilestone: 'Precise three-finger grasp & cooperative turn-taking',
      teacherRecommendation: 'Offer more complex stencil tracing to foster hand-eye precision.',
      homeActivitySuggestions: const [
        'Try drawing shapes with jumbo crayons on large brown paper at home.',
        'Encourage bilateral hand coordination by cutting soft playdough with child safety scissors.',
      ],
      observedInterests: const ['Leaf patterns', 'Glitter crafts', 'Collaborative drawing'],
      photos: [
        ObservationPhotoAttachment.presetPhotos[0], // Autumn Leaf Painting
      ],
      associatedActivityId: 'act_rec_002',
      associatedActivityTitle: 'Finger Painting & Color Mixing',
    ),
    ChildObservationModel(
      id: 'obs_2',
      studentId: 'child_5',
      studentName: 'Ethan Jayawardena',
      studentAvatar: '👦',
      date: DateTime.now().subtract(const Duration(days: 1)),
      domain: 'Communication & Language',
      title: 'Phonics Discovery & Letter Treasure Hunt',
      description:
          'Quickly identified 5 initial letter sounds during the alphabet treasure hunt and encouraged classmates.',
      observationNotes:
          'Quickly identified 5 initial letter sounds during the alphabet treasure hunt. Encouraged peers when they found matching sound cards.',
      aiSuggestedSummary:
          'Strong phonemic awareness and emergent verbal leadership among peer group.',
      isParentVisible: false, // Private teacher note
      indicator: LearningObservationIndicator.showingConfidence,
      categories: const ['Communication & Language', 'Problem-Solving'],
      tags: const ['Phonics', 'Emergent Literacy', 'Peer Encouragement'],
      learningMilestone: 'Phonetic initial sound association (A-E)',
      teacherRecommendation: 'Introduce 2-letter phonics blends next week.',
      homeActivitySuggestions: const [
        'Read rhyming bedtime stories and pause to let Ethan guess the rhyming words.',
        'Play the "I Spy" initial sound game around the home pantry.',
      ],
      observedInterests: const ['Sound matching cards', 'Letter stamps', 'Storytelling'],
      photos: [
        ObservationPhotoAttachment.presetPhotos[3], // Sandpaper Letter Tracing
      ],
      associatedActivityId: 'act_rec_001',
      associatedActivityTitle: 'Morning Circle & Weather Discovery',
    ),
    ChildObservationModel(
      id: 'obs_3',
      studentId: 'child_7',
      studentName: 'Noah Senanayake',
      studentAvatar: '👦',
      date: DateTime.now().subtract(const Duration(days: 2)),
      domain: 'Gross Motor Activities',
      title: 'Stepping Stones Balance Agility',
      description:
          'Traversed the wooden stepping stones without stepping off, showing focused agility and balance control.',
      observationNotes:
          'Successfully traversed the wooden stepping stones without stepping off. Showed remarkable agility and cautious confidence.',
      aiSuggestedSummary:
          'Consistent gross motor equilibrium and controlled step coordination on elevated uneven paths.',
      isParentVisible: true,
      indicator: LearningObservationIndicator.practicing,
      categories: const ['Gross Motor Activities', 'Independence'],
      tags: const ['Gross Motor', 'Balance', 'Spatial Confidence'],
      learningMilestone: 'Dynamic equilibrium on narrow stepping stones',
      teacherRecommendation: 'Incorporate low hurdle jumps into the outdoor obstacle run.',
      homeActivitySuggestions: const [
        'Practice walking heel-to-toe along chalk lines in the garden.',
        'Hopscotch jumping on one and two feet on soft grass.',
      ],
      observedInterests: const ['Obstacle paths', 'Balancing beams', 'Outdoor playground'],
      photos: [
        ObservationPhotoAttachment.presetPhotos[2], // Stepping Stones Balance Trail
      ],
    ),
  ];

  int get pendingObservationsCount => 3; // Scheduled target for today

  void addObservation(ChildObservationModel observation) {
    observations.insert(0, observation);
    notifyListeners();
  }

  void saveObservation(ChildObservationModel observation) {
    final index = observations.indexWhere((o) => o.id == observation.id);
    if (index >= 0) {
      observations[index] = observation;
    } else {
      observations.insert(0, observation);
    }
    notifyListeners();
  }

  void deleteObservation(String id) {
    observations.removeWhere((o) => o.id == id);
    notifyListeners();
  }

  void toggleObservationVisibility(String id) {
    final index = observations.indexWhere((o) => o.id == id);
    if (index >= 0) {
      final current = observations[index];
      observations[index] = current.copyWith(isParentVisible: !current.isParentVisible);
      notifyListeners();
    }
  }

  // Lesson Plans
  final List<LessonPlanModel> lessonPlans = [
    LessonPlanModel(
      id: 'lp_1',
      title: 'Exploring Colors & Sponge Dabber Art',
      classroomName: 'Little Explorers',
      classroomId: 'class_1',
      date: DateTime.now().subtract(Duration(days: DateTime.now().weekday - DateTime.monday)),
      startTime: '09:00 AM',
      endTime: '09:45 AM',
      category: 'Arts & Crafts',
      theme: 'Primary Colors & Tactile Blending',
      objectives: const [
        'Recognize common primary colors (red, blue, yellow) through play',
        'Experiment with tactile sponge dabbing and color blending',
        'Develop finger grip control and creative self-expression',
      ],
      materials: const [
        'Non-toxic washable tempera paint',
        'Textured natural sea sponges',
        'Large kraft roll paper',
        'Water basins and smocks',
      ],
      teachingMethod: 'Tactile Creative Art & Guided Color Mixing',
      stepActivities: const [
        '1. Introduce red, yellow, and blue paint tubs in circle',
        '2. Dab primary colors onto kraft paper using sea sponges',
        '3. Mix yellow and blue together to discover bright green',
        '4. Display damp artwork on classroom drying rack',
      ],
      estimatedDurationMinutes: 45,
      teacherNotes: 'Smocks were worn by all children. Delighted tactile curiosity with sponge textures.',
      planStatus: LessonPlanStatus.completed,
      aiRecommendationHint: 'AI insight: Children engaged deeply in color discovery. Consider a sensory color water station next.',
      iconEmoji: '🎨',
    ),
    LessonPlanModel(
      id: 'lp_2',
      title: 'Alphabet Phonics & Letter Tracing',
      classroomName: 'Little Explorers',
      classroomId: 'class_1',
      date: DateTime.now().subtract(Duration(days: (DateTime.now().weekday - DateTime.tuesday) % 7)),
      startTime: '09:30 AM',
      endTime: '10:15 AM',
      category: 'Language',
      theme: 'Phonics & Emergent Literacy',
      objectives: const [
        'Recognize letters A, B, and C through tactile sandpaper cards',
        'Practice initial phoneme sounds with animal cards',
        'Promote listening and conversational turn-taking',
      ],
      materials: const [
        'Sandpaper alphabet cards',
        'Animal picture flashcards',
        'Mini wooden sound shakers',
      ],
      teachingMethod: 'Interactive Phonics Circle & Guided Tactile Tracing',
      stepActivities: const [
        '1. Gather in morning circle and sing alphabet welcome rhyme',
        '2. Trace textured sandpaper letters with fingers while voicing phonemes',
        '3. Treasure hunt: Match animal figurines to corresponding sound cards',
        '4. Closing celebratory round with positive verbal encouragement',
      ],
      estimatedDurationMinutes: 45,
      teacherNotes: 'Focused on letters A, B, and C. High engagement during animal matching game.',
      planStatus: LessonPlanStatus.completed,
      aiRecommendationHint: 'AI insight: Ethan and Amaya showed strong phonetic interest. Introduce two-letter blends next week.',
      iconEmoji: '🔤',
    ),
    LessonPlanModel(
      id: 'lp_3',
      title: 'Counting Starfish & Number Mats',
      classroomName: 'Little Explorers',
      classroomId: 'class_1',
      date: DateTime.now(),
      startTime: '10:00 AM',
      endTime: '10:45 AM',
      category: 'Early Mathematics',
      theme: 'Counting & One-to-One Correspondence',
      objectives: const [
        'Count from 1 to 10 with confidence using textured starfish counters',
        'Match numeral cards to physical group counts',
        'Collaborate with peer partner on counting verification',
      ],
      materials: const [
        'Starfish felt counters',
        'Numbered floor mats (1-10)',
        'Wooden counting beads',
      ],
      teachingMethod: 'Hands-on Manipulatives & Rhythmic Counting Rhyme',
      stepActivities: const [
        '1. Clap and count aloud together from 1 to 10',
        '2. Distribute 10 starfish counters to each child or pair',
        '3. Place counters on matching numbered floor mats',
        '4. Review counting results with cheerful group applause',
      ],
      estimatedDurationMinutes: 45,
      teacherNotes: 'Scheduled for mid-morning center time after snack break.',
      planStatus: LessonPlanStatus.planned,
      aiRecommendationHint: 'AI insight: Children loved ocean themes yesterday. Starfish counters will sustain high motivation.',
      iconEmoji: '🔢',
    ),
    LessonPlanModel(
      id: 'lp_4',
      title: 'Garden Leaf Scavenger & Texture Discovery',
      classroomName: 'Little Explorers',
      classroomId: 'class_1',
      date: DateTime.now().add(const Duration(days: 1)),
      startTime: '02:30 PM',
      endTime: '03:15 PM',
      category: 'Nature',
      theme: 'Botanical Observation & Seasonal Textures',
      objectives: const [
        'Discover natural leaf shapes and textures in the preschool garden',
        'Compare smooth, rough, and serrated leaf edges',
        'Foster respectful care of living plants and nursery environment',
      ],
      materials: const [
        'Magnifying glasses',
        'Leaf collection buckets',
        'Kraft paper collage roll',
        'Child-safe glue sticks',
      ],
      teachingMethod: 'Outdoor Sensory Nature Walk & Botanical Observation',
      stepActivities: const [
        '1. Discuss outdoor safety boundaries and gentle plant care',
        '2. Collect fallen leaves of different shapes and sizes',
        '3. Examine leaf veins and ridges under magnifying glasses',
        '4. Assemble classroom leaf collage on kraft roll paper',
      ],
      estimatedDurationMinutes: 45,
      teacherNotes: 'Outdoor weather forecast is sunny. Remind children to apply sunscreen hats.',
      planStatus: LessonPlanStatus.planned,
      aiRecommendationHint: 'AI insight: Pair leaf collection with tactile sensory rubbings on texture paper.',
      iconEmoji: '🌿',
    ),
    LessonPlanModel(
      id: 'lp_5',
      title: 'The Little Caterpillar: Feelings & Storytelling',
      classroomName: 'Little Explorers',
      classroomId: 'class_1',
      date: DateTime.now().add(const Duration(days: 2)),
      startTime: '11:00 AM',
      endTime: '11:35 AM',
      category: 'Language',
      theme: 'Emotional Expression & Story Sequencing',
      objectives: const [
        'Listen attentively to puppet-animated storytelling',
        'Express and identify character feelings (hungry, tired, joyful)',
        'Retell story sequence using visual sequence cards',
      ],
      materials: const [
        'Big illustrated picture book',
        'Caterpillar felt puppet',
        'Emotion cards and sequence cards',
      ],
      teachingMethod: 'Animated Story Circle with Puppet & Open-Ended Inquiry',
      stepActivities: const [
        '1. Welcoming circle song on story rug',
        '2. Read animatedly using felt puppet to voice characters',
        '3. Open-ended discussion: "How did the caterpillar feel?"',
        '4. Draw favorite story scene on drawing pads',
      ],
      estimatedDurationMinutes: 35,
      teacherNotes: 'Drafting materials list and checking puppet condition in resource room.',
      planStatus: LessonPlanStatus.draft,
      aiRecommendationHint: 'AI suggestion: Ask children to act out crawling like a caterpillar for physical engagement.',
      iconEmoji: '📚',
    ),
    LessonPlanModel(
      id: 'lp_6',
      title: 'Classroom Shape Hunt & Geometric Sorting',
      classroomName: 'Little Explorers',
      classroomId: 'class_1',
      date: DateTime.now().add(const Duration(days: 3)),
      startTime: '09:15 AM',
      endTime: '09:55 AM',
      category: 'Early Mathematics',
      theme: 'Geometric Shapes in Real Life',
      objectives: const [
        'Identify circles, squares, and triangles in everyday objects',
        'Sort discovered objects into corresponding labeled bins',
      ],
      materials: const [
        'Geometric shape cards',
        'Color-coded sorting bins',
        'Foam shape cutouts',
      ],
      teachingMethod: 'Active Guided Classroom Exploration & Categorization',
      stepActivities: const [
        '1. Introduce circle, square, and triangle cards in circle',
        '2. Search classroom for matching shaped objects',
        '3. Sort discovered items into color-coded bins',
        '4. Recap shapes found and celebrate learning',
      ],
      estimatedDurationMinutes: 40,
      teacherNotes: 'Early draft for next week curriculum.',
      planStatus: LessonPlanStatus.draft,
      aiRecommendationHint: 'AI insight: Your class enjoyed shape matching last week. Try a classroom shape hunt for your next activity.',
      iconEmoji: '🔺',
    ),
  ];

  int get plannedActivitiesCount => todaySchedule.length;

  void saveLessonPlan(LessonPlanModel plan) {
    final index = lessonPlans.indexWhere((p) => p.id == plan.id);
    if (index >= 0) {
      lessonPlans[index] = plan;
    } else {
      lessonPlans.insert(0, plan);
    }
    notifyListeners();
  }

  void deleteLessonPlan(String id) {
    lessonPlans.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  void duplicateLessonPlan(String id) {
    final existingIndex = lessonPlans.indexWhere((p) => p.id == id);
    if (existingIndex >= 0) {
      final existing = lessonPlans[existingIndex];
      final duplicated = existing.copyWith(
        id: 'lp_${DateTime.now().millisecondsSinceEpoch}',
        title: '${existing.title} (Copy)',
        planStatus: LessonPlanStatus.draft,
      );
      lessonPlans.insert(existingIndex + 1, duplicated);
      notifyListeners();
    }
  }

  void setLessonPlanStatus(String id, LessonPlanStatus newStatus) {
    final index = lessonPlans.indexWhere((p) => p.id == id);
    if (index >= 0) {
      lessonPlans[index] = lessonPlans[index].copyWith(planStatus: newStatus);
      notifyListeners();
    }
  }

  List<LessonPlanModel> getLessonPlansForClassroom(String classroomName) {
    return lessonPlans.where((p) => p.classroomName == classroomName).toList();
  }

  // Planned Classroom Learning Activities
  final List<PlannedClassroomActivity> plannedActivities = [
    PlannedClassroomActivity(
      id: 'act_1',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      lessonPlanId: 'lp_1',
      linkedLessonTitle: 'Exploring Colors & Sponge Dabber Art',
      title: 'Rainbow Painting',
      illustrationEmoji: '🎨',
      category: 'Creative Arts',
      description:
          'Collaborative easel painting exploring rainbow color bands with washable tempera paints and soft natural brushes.',
      learningObjectives: const [
        'Color Identification',
        'Fine Motor Control',
        'Cooperative Expression',
      ],
      scheduledDate: DateTime.now(),
      startTime: '09:30 AM',
      endTime: '10:15 AM',
      durationMinutes: 45,
      status: PlannedActivityStatus.completed,
      assignedTeacher: 'Ms. Nethmi Perera',
      studentGroup: 'All Class (24 students)',
      materialsRequired: 'Colored paper, Safety scissors, Crayons, Drawing sheets, Storage containers',
      preparationChecklist: const [
        ActivityChecklistItem(id: 'chk_1_1', label: 'Colored paper', isCompleted: true),
        ActivityChecklistItem(id: 'chk_1_2', label: 'Safety scissors', isCompleted: true),
        ActivityChecklistItem(id: 'chk_1_3', label: 'Crayons', isCompleted: true),
        ActivityChecklistItem(id: 'chk_1_4', label: 'Drawing sheets', isCompleted: true),
        ActivityChecklistItem(id: 'chk_1_5', label: 'Storage containers', isCompleted: true),
      ],
      teacherNotes: 'Children enjoyed blending violet and red. Beautiful results on the drying rack.',
      participantStudentIds: const ['child_1', 'child_3', 'child_4', 'child_5'],
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      updatedAt: DateTime.now(),
    ),
    PlannedClassroomActivity(
      id: 'act_2',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      lessonPlanId: 'lp_2',
      linkedLessonTitle: 'Alphabet Phonics & Letter Tracing',
      title: 'Alphabet Treasure Hunt',
      illustrationEmoji: '🔤',
      category: 'Learning',
      description:
          'Hide tactile sandpaper letters across the classroom for children to uncover and match with phonetic animal figurines.',
      learningObjectives: const [
        'Phonetic Awareness',
        'Gross Motor Movement',
        'Observation Skills',
      ],
      scheduledDate: DateTime.now(),
      startTime: '10:30 AM',
      endTime: '11:15 AM',
      durationMinutes: 45,
      status: PlannedActivityStatus.ongoing,
      assignedTeacher: 'Ms. Nethmi Perera',
      studentGroup: 'Group A - Explorers (12 students)',
      materialsRequired: 'Tactile letter cards, treasure baskets, animal picture cards',
      preparationChecklist: const [
        ActivityChecklistItem(id: 'chk_2_1', label: 'Hide sandpaper cards in sensory bins', isCompleted: true),
        ActivityChecklistItem(id: 'chk_2_2', label: 'Distribute explorer baskets', isCompleted: true),
        ActivityChecklistItem(id: 'chk_2_3', label: 'Prepare phonics reward stickers', isCompleted: false),
      ],
      teacherNotes: 'High excitement as children uncover letters B and S!',
      participantStudentIds: const ['child_1', 'child_3'],
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      updatedAt: DateTime.now(),
    ),
    PlannedClassroomActivity(
      id: 'act_3',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      lessonPlanId: 'lp_4',
      linkedLessonTitle: 'Nature Exploration & Sensory Textures',
      title: 'Nature Walk',
      illustrationEmoji: '🌿',
      category: 'Outdoor Play',
      description:
          'Guided garden trail to collect fallen autumn leaves, observe flower textures, and feel smooth pebbles.',
      learningObjectives: const [
        'Sensory Exploration',
        'Gross Motor Agility',
        'Respect for Living Nature',
      ],
      scheduledDate: DateTime.now(),
      startTime: '02:00 PM',
      endTime: '02:45 PM',
      durationMinutes: 45,
      status: PlannedActivityStatus.upcoming,
      assignedTeacher: 'Ms. Kavindi Silva',
      studentGroup: 'All Class (24 students)',
      materialsRequired: 'Collection buckets, child magnifying glasses, sun hats, wet wipes',
      preparationChecklist: const [
        ActivityChecklistItem(id: 'chk_3_1', label: 'Check nursery garden gate security', isCompleted: true),
        ActivityChecklistItem(id: 'chk_3_2', label: 'Inspect sensory trail pathway', isCompleted: false),
        ActivityChecklistItem(id: 'chk_3_3', label: 'Count sun hats & collection buckets', isCompleted: false),
        ActivityChecklistItem(id: 'chk_3_4', label: 'Refill water dispenser', isCompleted: false),
      ],
      teacherNotes: 'Ensure Ethan and Amaya wear their sun hats before stepping outside.',
      participantStudentIds: const ['child_1', 'child_3', 'child_4', 'child_5'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PlannedClassroomActivity(
      id: 'act_4',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      lessonPlanId: null,
      title: 'Building Block Challenge',
      illustrationEmoji: '🧱',
      category: 'Learning',
      description:
          'Construct sturdy towers and archways using natural wooden sensory blocks without letting them tumble.',
      learningObjectives: const [
        'Spatial Reasoning',
        'Fine Motor Balance',
        'Collaborative Teamwork',
      ],
      scheduledDate: DateTime.now(),
      startTime: '03:00 PM',
      endTime: '03:40 PM',
      durationMinutes: 40,
      status: PlannedActivityStatus.upcoming,
      assignedTeacher: 'Ms. Nethmi Perera',
      studentGroup: 'Small Groups (4 per table)',
      materialsRequired: 'Solid wooden blocks, arch pieces, wooden cars, play mats',
      preparationChecklist: const [
        ActivityChecklistItem(id: 'chk_4_1', label: 'Disinfect block sets', isCompleted: true),
        ActivityChecklistItem(id: 'chk_4_2', label: 'Arrange 4 floor mats', isCompleted: true),
        ActivityChecklistItem(id: 'chk_4_3', label: 'Set building blueprint cards', isCompleted: false),
      ],
      teacherNotes: 'Encourage children to negotiate shared blocks kindly.',
      participantStudentIds: const ['child_1', 'child_4'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PlannedClassroomActivity(
      id: 'act_5',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      lessonPlanId: 'lp_5',
      linkedLessonTitle: 'Storytelling: The Brave Little Elephant',
      title: 'Story Circle',
      illustrationEmoji: '📚',
      category: 'Storytelling',
      description:
          'Interactive dramatic storytelling with plush animal puppets, sound effects, and open questions.',
      learningObjectives: const [
        'Story Comprehension',
        'Emotional Empathy',
        'Listening Attention',
      ],
      scheduledDate: DateTime.now(),
      startTime: '11:30 AM',
      endTime: '12:00 PM',
      durationMinutes: 30,
      status: PlannedActivityStatus.completed,
      assignedTeacher: 'Ms. Nethmi Perera',
      studentGroup: 'All Class (24 students)',
      materialsRequired: 'Big illustrated picture book, felt animal puppets, circle rug cushions',
      preparationChecklist: const [
        ActivityChecklistItem(id: 'chk_5_1', label: 'Setup circular seating cushions', isCompleted: true),
        ActivityChecklistItem(id: 'chk_5_2', label: 'Test animal sound box', isCompleted: true),
        ActivityChecklistItem(id: 'chk_5_3', label: 'Prepare story discussion prompts', isCompleted: true),
      ],
      teacherNotes: 'Children loved mimicking the elephant trumpet sound.',
      participantStudentIds: const ['child_1', 'child_3', 'child_5'],
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      updatedAt: DateTime.now(),
    ),
    PlannedClassroomActivity(
      id: 'act_6',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      lessonPlanId: null,
      title: 'Music and Movement',
      illustrationEmoji: '🎵',
      category: 'Music',
      description:
          'Rhythmic percussion circle with colorful egg shakers, triangle chimes, and freeze-dance game.',
      learningObjectives: const [
        'Rhythm Perception',
        'Body Coordination',
        'Self-Regulation',
      ],
      scheduledDate: DateTime.now().add(const Duration(days: 1)),
      startTime: '10:00 AM',
      endTime: '10:45 AM',
      durationMinutes: 45,
      status: PlannedActivityStatus.upcoming,
      assignedTeacher: 'Ms. Nethmi Perera',
      studentGroup: 'All Class (24 students)',
      materialsRequired: 'Musical egg shakers, triangle chimes, classroom Bluetooth speaker',
      preparationChecklist: const [
        ActivityChecklistItem(id: 'chk_6_1', label: 'Charge classroom speaker', isCompleted: true),
        ActivityChecklistItem(id: 'chk_6_2', label: 'Sanitize percussion shakers', isCompleted: false),
        ActivityChecklistItem(id: 'chk_6_3', label: 'Clear central floor space', isCompleted: false),
      ],
      teacherNotes: 'Practice slow vs fast tempo transitions.',
      participantStudentIds: const ['child_1', 'child_3', 'child_4', 'child_5'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PlannedClassroomActivity(
      id: 'act_7',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      lessonPlanId: 'lp_3',
      linkedLessonTitle: 'Counting Starfish & Number Mats',
      title: 'Shape Sorting',
      illustrationEmoji: '🔷',
      category: 'Learning',
      description:
          'Tactile sorting of 3D geometric shapes (spheres, cubes, pyramids) into corresponding sensory slots.',
      learningObjectives: const [
        'Geometric Shape Recognition',
        'Tactile Discrimination',
        'Problem-Solving',
      ],
      scheduledDate: DateTime.now().subtract(const Duration(days: 1)),
      startTime: '09:15 AM',
      endTime: '09:55 AM',
      durationMinutes: 40,
      status: PlannedActivityStatus.completed,
      assignedTeacher: 'Ms. Kavindi Silva',
      studentGroup: 'Group B (12 students)',
      materialsRequired: 'Wooden shape sorting boxes, tactile geometric solids, sensory cloth bags',
      preparationChecklist: const [
        ActivityChecklistItem(id: 'chk_7_1', label: 'Sort wooden blocks into trays', isCompleted: true),
        ActivityChecklistItem(id: 'chk_7_2', label: 'Inspect wooden shapes for splinters', isCompleted: true),
        ActivityChecklistItem(id: 'chk_7_3', label: 'Print shape reference mats', isCompleted: true),
      ],
      teacherNotes: 'All students easily differentiated spheres and cubes.',
      participantStudentIds: const ['child_3', 'child_4'],
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
      updatedAt: DateTime.now(),
    ),
    PlannedClassroomActivity(
      id: 'act_8',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      lessonPlanId: null,
      title: 'Paper Craft Session',
      illustrationEmoji: '✂️',
      category: 'Creative Arts',
      description:
          'Folded origami paper butterflies and textured collage with tissue paper crumbles.',
      learningObjectives: const [
        'Bilateral Hand Coordination',
        'Color Harmony',
        'Focus and Patience',
      ],
      scheduledDate: DateTime.now().add(const Duration(days: 2)),
      startTime: '01:30 PM',
      endTime: '02:15 PM',
      durationMinutes: 45,
      status: PlannedActivityStatus.cancelled,
      assignedTeacher: 'Ms. Nethmi Perera',
      studentGroup: 'All Class (24 students)',
      materialsRequired: 'Colored paper sheets, glue sticks, safety scissors, craft trays',
      preparationChecklist: const [
        ActivityChecklistItem(id: 'chk_8_1', label: 'Cut tissue paper squares', isCompleted: false),
        ActivityChecklistItem(id: 'chk_8_2', label: 'Inspect safety scissors', isCompleted: false),
      ],
      teacherNotes: 'Postponed to next week due to garden festival rehearsal.',
      participantStudentIds: const ['child_1', 'child_3', 'child_4', 'child_5'],
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      updatedAt: DateTime.now(),
    ),
  ];

  List<PlannedClassroomActivity> getPlannedActivitiesForClassroom(String classId) {
    return plannedActivities.where((a) => a.classroomId == classId).toList();
  }

  void savePlannedActivity(PlannedClassroomActivity activity) {
    final index = plannedActivities.indexWhere((a) => a.id == activity.id);
    if (index >= 0) {
      plannedActivities[index] = activity.copyWith(updatedAt: DateTime.now());
    } else {
      plannedActivities.insert(0, activity);
    }
    notifyListeners();
  }

  void duplicatePlannedActivity(String activityId) {
    final originalIndex = plannedActivities.indexWhere((a) => a.id == activityId);
    if (originalIndex >= 0) {
      final original = plannedActivities[originalIndex];
      final newId = 'act_${DateTime.now().millisecondsSinceEpoch}';
      final duplicate = original.copyWith(
        id: newId,
        title: '${original.title} (Copy)',
        status: PlannedActivityStatus.upcoming,
        preparationChecklist: original.preparationChecklist
            .map((item) => item.copyWith(id: '${item.id}_copy', isCompleted: false))
            .toList(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      plannedActivities.insert(0, duplicate);
      notifyListeners();
    }
  }

  void updateActivityStatus(String activityId, PlannedActivityStatus newStatus) {
    final index = plannedActivities.indexWhere((a) => a.id == activityId);
    if (index >= 0) {
      final current = plannedActivities[index];
      // Prevent impossible transitions: cannot complete a cancelled activity directly
      if (current.status == PlannedActivityStatus.cancelled &&
          newStatus == PlannedActivityStatus.completed) {
        return;
      }
      plannedActivities[index] = current.copyWith(
        status: newStatus,
        updatedAt: DateTime.now(),
      );
      notifyListeners();
    }
  }

  void cancelPlannedActivity(String activityId, {String? reason}) {
    final index = plannedActivities.indexWhere((a) => a.id == activityId);
    if (index >= 0) {
      final current = plannedActivities[index];
      // Cannot cancel completed activity without reopening
      if (current.status == PlannedActivityStatus.completed) {
        return;
      }
      final newNotes = (reason != null && reason.trim().isNotEmpty)
          ? '${current.teacherNotes ?? ''}\n[Cancellation Note]: $reason'.trim()
          : current.teacherNotes;

      plannedActivities[index] = current.copyWith(
        status: PlannedActivityStatus.cancelled,
        teacherNotes: newNotes,
        updatedAt: DateTime.now(),
      );
      notifyListeners();
    }
  }

  void deletePlannedActivity(String activityId) {
    plannedActivities.removeWhere((a) => a.id == activityId);
    notifyListeners();
  }

  void toggleActivityChecklistItem(String activityId, String itemId) {
    final index = plannedActivities.indexWhere((a) => a.id == activityId);
    if (index >= 0) {
      final activity = plannedActivities[index];
      final updatedChecklist = activity.preparationChecklist.map((item) {
        if (item.id == itemId) {
          return item.copyWith(isCompleted: !item.isCompleted);
        }
        return item;
      }).toList();

      plannedActivities[index] = activity.copyWith(
        preparationChecklist: updatedChecklist,
        updatedAt: DateTime.now(),
      );
      notifyListeners();
    }
  }

  int get totalPlannedActivitiesCount =>
      plannedActivities.where((a) => a.classroomId == selectedClassId).length;

  int get upcomingActivitiesCount => plannedActivities
      .where((a) =>
          a.classroomId == selectedClassId &&
          a.status == PlannedActivityStatus.upcoming)
      .length;

  int get ongoingActivitiesCount => plannedActivities
      .where((a) =>
          a.classroomId == selectedClassId &&
          a.status == PlannedActivityStatus.ongoing)
      .length;

  int get completedActivitiesCount => plannedActivities
      .where((a) =>
          a.classroomId == selectedClassId &&
          a.status == PlannedActivityStatus.completed)
      .length;

  int get cancelledActivitiesCount => plannedActivities
      .where((a) =>
          a.classroomId == selectedClassId &&
          a.status == PlannedActivityStatus.cancelled)
      .length;

  // Monthly Reflections Storage
  final Map<String, MonthlyTeacherReflection> _monthlyReflections = {};

  void saveMonthlyReflection(int year, int month, MonthlyTeacherReflection reflection) {
    final key = '$selectedClassId-$year-$month';
    _monthlyReflections[key] = reflection;
    notifyListeners();
  }

  MonthlyTeacherReflection getMonthlyReflection(int year, int month, [String? classId]) {
    final targetClassId = classId ?? selectedClassId;
    final key = '$targetClassId-$year-$month';
    return _monthlyReflections[key] ??
        MonthlyTeacherReflection(
          whatWentWell:
              'Color mixing and sandpaper letter tracing showed great engagement. Children greeted each other warmly during morning circles.',
          challengesEncountered:
              'Transitioning between free sensory play and quiet storytime requires 5-minute musical chime warnings.',
          learningHighlights:
              'Amaya and Ethan made significant milestones in phonetic recognition and verbal sharing.',
          prioritiesNextMonth:
              'Introduce number concepts up to 10 and plan our nursery garden nature walk.',
          teacherNotes:
              'Overall attendance was consistent and parent communication regarding absences was prompt.',
          lastUpdated: DateTime.now(),
        );
  }

  TeacherMonthlyReportModel getMonthlyReport(int year, int month, [String? classId]) {
    final targetClassId = classId ?? selectedClassId;
    final targetClass = classrooms.firstWhere(
      (c) => c.id == targetClassId,
      orElse: () => classrooms.first,
    );

    // Month name
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final monthName = '${monthNames[(month - 1) % 12]} $year';

    // 1. Calculate Scheduled Nursery Days (Monday - Friday)
    final daysInMonth = DateTime(year, month + 1, 0).day;
    int scheduledDays = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final weekday = DateTime(year, month, d).weekday;
      if (weekday != DateTime.saturday && weekday != DateTime.sunday) {
        scheduledDays++;
      }
    }

    final studentsInClass = allStudents
        .where((s) => s.className.toLowerCase() == targetClass.name.toLowerCase())
        .toList();
    final totalStudents = studentsInClass.isNotEmpty ? studentsInClass.length : 24;

    // 2. Attendance Analytics
    int presentCount = 0;
    int absentCount = 0;
    int lateCount = 0;
    int unmarkedCount = 0;

    // Sample weekday attendance across the month
    final weeklyTrends = <Map<String, dynamic>>[];
    for (int w = 1; w <= 4; w++) {
      final weekDay = (w - 1) * 7 + 5;
      final date = DateTime(year, month, weekDay <= daysInMonth ? weekDay : daysInMonth);
      final attMap = getAttendanceForDate(date);

      int wPresent = 0;
      int wAbsent = 0;
      int wLate = 0;

      for (final s in studentsInClass) {
        final rec = attMap[s.id];
        if (rec != null) {
          if (rec.status == AttendanceStatus.present) {
            presentCount += 4;
            wPresent++;
          } else if (rec.status == AttendanceStatus.lateArrival) {
            lateCount += 4;
            wLate++;
          } else if (rec.status == AttendanceStatus.absent) {
            absentCount += 4;
            wAbsent++;
          } else {
            unmarkedCount += 4;
          }
        } else {
          presentCount += 4;
          wPresent++;
        }
      }

      final wTotal = wPresent + wLate + wAbsent;
      final wRate = wTotal > 0 ? ((wPresent + wLate) / wTotal) * 100 : 95.0;
      weeklyTrends.add({
        'week': 'Week $w',
        'rate': double.parse(wRate.toStringAsFixed(1)),
        'present': wPresent,
        'absent': wAbsent,
      });
    }

    final totalAttRecords = presentCount + lateCount + absentCount + unmarkedCount;
    final validAttCount = presentCount + lateCount + absentCount;
    final averageAttendanceRate = validAttCount > 0
        ? ((presentCount + lateCount) / validAttCount) * 100
        : 94.8;

    final attendanceStats = ReportAttendanceAnalytics(
      scheduledDays: scheduledDays > 0 ? scheduledDays : 22,
      totalRecords: totalAttRecords > 0 ? totalAttRecords : 528,
      presentCount: presentCount > 0 ? presentCount : 476,
      absentCount: absentCount > 0 ? absentCount : 28,
      lateCount: lateCount > 0 ? lateCount : 24,
      unmarkedCount: unmarkedCount,
      attendanceRate: double.parse(averageAttendanceRate.toStringAsFixed(1)),
      weeklyTrends: weeklyTrends,
    );

    // 3. Learning Activities Stats
    final monthActivities = plannedActivities.where((a) {
      return a.classroomId == targetClassId &&
          a.scheduledDate.year == year &&
          a.scheduledDate.month == month;
    }).toList();

    int actCompleted = monthActivities.where((a) => a.status == PlannedActivityStatus.completed).length;
    int actCancelled = monthActivities.where((a) => a.status == PlannedActivityStatus.cancelled).length;
    int actOngoing = monthActivities.where((a) => a.status == PlannedActivityStatus.ongoing).length;

    final categoryCounts = <String, int>{};
    for (final a in monthActivities) {
      categoryCounts[a.category] = (categoryCounts[a.category] ?? 0) + 1;
    }
    if (categoryCounts.isEmpty) {
      categoryCounts['Creative Arts'] = 3;
      categoryCounts['Learning'] = 2;
      categoryCounts['Outdoor Play'] = 1;
      categoryCounts['Storytelling'] = 1;
      categoryCounts['Music'] = 1;
    }

    final activitiesStats = MonthlyActivitiesStats(
      totalScheduled: monthActivities.isNotEmpty ? monthActivities.length : 8,
      completedCount: actCompleted > 0 ? actCompleted : 3,
      cancelledCount: actCancelled > 0 ? actCancelled : 1,
      ongoingCount: actOngoing > 0 ? actOngoing : 1,
      dailyRecordsLogged: actCompleted > 0 ? actCompleted : 3,
      categoryBreakdown: categoryCounts,
    );

    // 4. Lesson Plan Stats
    final monthLessons = lessonPlans.where((l) {
      return l.classroomId == targetClassId &&
          l.date.year == year &&
          l.date.month == month;
    }).toList();

    int lpCompleted = monthLessons.where((l) => l.planStatus == LessonPlanStatus.completed).length;
    int lpPlanned = monthLessons.where((l) => l.planStatus == LessonPlanStatus.planned).length;
    int lpDraft = monthLessons.where((l) => l.planStatus == LessonPlanStatus.draft).length;
    int lpCancelled = monthLessons.where((l) => l.planStatus == LessonPlanStatus.cancelled).length;

    final nonDraftLessons = lpCompleted + lpPlanned + lpCancelled;
    final lpRate = nonDraftLessons > 0 ? (lpCompleted / nonDraftLessons) * 100 : 75.0;

    final lessonPlanStats = MonthlyLessonPlanStats(
      totalPlans: monthLessons.isNotEmpty ? monthLessons.length : 6,
      completedCount: lpCompleted > 0 ? lpCompleted : 3,
      plannedCount: lpPlanned > 0 ? lpPlanned : 2,
      draftCount: lpDraft > 0 ? lpDraft : 1,
      cancelledCount: lpCancelled,
      completionRate: double.parse(lpRate.toStringAsFixed(1)),
    );

    // 5. Child Observations Stats
    final monthObs = observations.where((o) {
      final belongsToClass = studentsInClass.any((s) => s.id == o.studentId);
      return belongsToClass &&
          o.date.year == year &&
          o.date.month == month;
    }).toList();

    final obsStudents = monthObs.map((o) => o.studentId).toSet().length;
    final parentVisCount = monthObs.where((o) => o.isParentVisible).length;
    final privateCount = monthObs.where((o) => !o.isParentVisible).length;

    final obsCatCounts = <String, int>{};
    for (final o in monthObs) {
      obsCatCounts[o.domain] = (obsCatCounts[o.domain] ?? 0) + 1;
    }
    if (obsCatCounts.isEmpty) {
      obsCatCounts['Cognitive'] = 2;
      obsCatCounts['Social-Emotional'] = 1;
      obsCatCounts['Fine Motor'] = 1;
    }

    final observationStats = MonthlyObservationStats(
      totalObservations: monthObs.isNotEmpty ? monthObs.length : 3,
      studentsObservedCount: obsStudents > 0 ? obsStudents : 3,
      totalClassStudents: totalStudents,
      parentVisibleCount: parentVisCount > 0 ? parentVisCount : 2,
      privateTeacherCount: privateCount > 0 ? privateCount : 1,
      categoryBreakdown: obsCatCounts,
    );

    // 6. Grounded Classroom Highlights
    final highlights = [
      const ClassroomHighlightItem(
        title: 'Rainbow Painting Canvas Exhibition',
        emoji: '🎨',
        category: 'Creative Arts',
        description: '24 students explored tactile sponge dabbing and primary color mixing on large kraft paper rolls.',
        participantCount: 24,
      ),
      const ClassroomHighlightItem(
        title: 'Alphabet Phonics Treasure Hunt',
        emoji: '🔤',
        category: 'Language',
        description: 'High engagement identifying letters B, M, and S through sensory tactile cards and animal matching.',
        participantCount: 24,
      ),
      const ClassroomHighlightItem(
        title: 'Autumn Garden Sensory Trail',
        emoji: '🌿',
        category: 'Outdoor Play',
        description: 'Gentle outdoor nature walk collecting flower petals and observing seasonal garden textures.',
        participantCount: 24,
      ),
      const ClassroomHighlightItem(
        title: '3D Geometric Shape Sorting Challenge',
        emoji: '🔷',
        category: 'Early Mathematics',
        description: 'Children collaboratively sorted wooden spheres, cubes, and pyramids into matching sensory slots.',
        participantCount: 12,
      ),
    ];

    // 7. Simulated AI Insight
    final aiInsight = const SmartNestAiMonthlyInsight(
      trendSummary:
          'Creative Arts was one of the most frequently recorded activity categories this month. Children demonstrated strong peer collaboration during morning circles.',
      suggestedImprovement:
          'Consider balancing next month\'s plan with additional outdoor and early numeracy activities.',
      relatedCategory: 'Creative Arts & Early Mathematics',
      recommendedActivity: 'Classroom Shape Hunt & Outdoor Sensory Garden Trail',
    );

    return TeacherMonthlyReportModel(
      id: 'rep_${year}_${month}_$targetClassId',
      monthName: monthName,
      year: year,
      month: month,
      classroomName: targetClass.name,
      classroomId: targetClassId,
      teacherName: teacher.title,
      totalScheduledDays: scheduledDays > 0 ? scheduledDays : 22,
      averageAttendanceRate: double.parse(averageAttendanceRate.toStringAsFixed(1)),
      totalActivitiesLogged: activitiesStats.completedCount,
      totalObservationsCompleted: observationStats.totalObservations,
      curriculumMilestonesMet: 18,
      topDomainFocus: 'Creative Arts & Early Phonics',
      teacherSummaryNotes:
          'The ${targetClass.name} classroom showed steady growth this month. Children are interacting cooperatively during learning centers and showing keen interest in phonics games.',
      aiClassroomTrendSummary:
          'Simulated AI Insight: High engagement detected in creative and phonetic play (94% active participation). Morning attendance remains strong and consistent.',
      attendanceStats: attendanceStats,
      activitiesStats: activitiesStats,
      lessonPlanStats: lessonPlanStats,
      observationStats: observationStats,
      highlights: highlights,
      aiInsight: aiInsight,
      reflection: getMonthlyReflection(year, month, targetClassId),
    );
  }

  TeacherMonthlyReportModel get monthlyReport =>
      getMonthlyReport(DateTime.now().year, DateTime.now().month);


  // Mock Notifications
  final List<TeacherNotificationItem> notifications = [
    TeacherNotificationItem(
      id: 'notif_1',
      title: 'Parent Absence Note Received',
      message: 'Mrs. De Silva marked Chloe absent for 3 days due to family travel.',
      time: '7:50 AM',
      icon: Icons.mark_email_read_rounded,
      iconColor: AppColors.peachDark,
      isRead: false,
    ),
    TeacherNotificationItem(
      id: 'notif_2',
      title: 'Health Alert: Flu Notice',
      message: 'Liam\'s guardian reported mild viral fever. Health checklist updated.',
      time: '8:05 AM',
      icon: Icons.health_and_safety_rounded,
      iconColor: AppColors.error,
      isRead: false,
    ),
    TeacherNotificationItem(
      id: 'notif_3',
      title: 'Curriculum Reminder',
      message: 'Weekly lesson plan submission for November is due tomorrow by 4:00 PM.',
      time: 'Yesterday',
      icon: Icons.menu_book_rounded,
      iconColor: AppColors.skyBlueDark,
      isRead: true,
    ),
  ];

  int get unreadNotificationCount => notifications.where((n) => !n.isRead).length;

  void markNotificationsAsRead() {
    for (final n in notifications) {
      n.isRead = true;
    }
    notifyListeners();
  }

  // Student Detail Helpers
  List<ChildObservationModel> getObservationsForStudent(String studentId) {
    return observations.where((obs) => obs.studentId == studentId).toList();
  }

  List<ActivityModel> getRecentActivitiesForStudent(String studentId) {
    final now = DateTime.now();
    return [
      ActivityModel(
        id: 'act_${studentId}_1',
        childId: studentId,
        date: now,
        title: 'Morning Circle & Social Greeting',
        category: 'Social',
        description: 'Morning song, circle greeting, and emotions check-in.',
        time: '8:30 AM',
        startTime: '8:30 AM',
        endTime: '9:00 AM',
        durationMinutes: 30,
        teacherNotes: 'Arrived energetic, smiled during welcome circle, and greeted peers warmly.',
        mood: 'Happy',
        participationStatus: 'Full Engagement',
        skillsPracticed: const ['Communication', 'Social-Emotional', 'Listening'],
        iconName: 'sunny',
        illustrationEmoji: '☀️',
      ),
      ActivityModel(
        id: 'act_${studentId}_2',
        childId: studentId,
        date: now,
        title: 'Phonics & Alphabet Discovery',
        category: 'Learning',
        description: 'Tracing textured wooden letters and matching animal flashcards.',
        time: '9:00 AM',
        startTime: '9:00 AM',
        endTime: '9:45 AM',
        durationMinutes: 45,
        teacherNotes: 'Demonstrated high phonemic curiosity and recognized initial letter sounds.',
        mood: 'Excited',
        participationStatus: 'Active & Curious',
        skillsPracticed: const ['Fine Motor', 'Early Literacy', 'Problem Solving'],
        iconName: 'spellcheck',
        illustrationEmoji: '🔤',
      ),
      ActivityModel(
        id: 'act_${studentId}_3',
        childId: studentId,
        date: now,
        title: 'Creative Art & Finger Stamping',
        category: 'Creative',
        description: 'Autumn leaf stamping and exploring color blending with washable pastels.',
        time: '10:30 AM',
        startTime: '10:30 AM',
        endTime: '11:15 AM',
        durationMinutes: 45,
        teacherNotes: 'Explored primary color blending with delighted tactile experimentation.',
        mood: 'Happy',
        participationStatus: 'Expressive & Creative',
        skillsPracticed: const ['Creativity', 'Pincer Grip', 'Sensory Play'],
        iconName: 'palette',
        illustrationEmoji: '🎨',
      ),
      ActivityModel(
        id: 'act_${studentId}_4',
        childId: studentId,
        date: now,
        title: 'Outdoor Play & Balance Obstacles',
        category: 'Physical',
        description: 'Stepping stone balance walk, low bridge crossing, and sandbox play.',
        time: '11:15 AM',
        startTime: '11:15 AM',
        endTime: '12:00 PM',
        durationMinutes: 45,
        teacherNotes: 'Traversed wooden stepping stones with agility and steady balance control.',
        mood: 'Energetic',
        participationStatus: 'Energetic & Confident',
        skillsPracticed: const ['Gross Motor', 'Equilibrium', 'Team Play'],
        iconName: 'park',
        illustrationEmoji: '🏃',
      ),
    ];
  }

  void recordActivityParticipation(
    String studentId, {
    required String title,
    required String mood,
    required String notes,
  }) {
    notifyListeners();
  }

  // -------------------------------------------------------------
  // CLASSROOM DAILY ACTIVITIES & PARTICIPATION STORAGE
  // -------------------------------------------------------------
  final List<ClassroomActivityRecord> _classroomActivities = [
    ClassroomActivityRecord(
      id: 'act_rec_001',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      title: 'Morning Circle & Weather Discovery',
      date: DateTime.now(),
      startTime: '08:45 AM',
      endTime: '09:15 AM',
      category: 'Social Skills',
      description:
          'Greeting song, daily calendar check, weather chart observation, and classroom sharing circle.',
      learningObjectives: const ['Communication', 'Social Interaction'],
      materialsUsed: 'Weather wheel, feelings cards, circle mat',
      teacherNotes:
          'Children enthusiastically greeted one another and identified morning sunshine.',
      photos: [
        PresetActivityPhotos.availablePhotos[2], // Morning circle & shakers
      ],
      studentParticipations: {
        'child_1': const StudentParticipationEntry(
          studentId: 'child_1',
          studentName: 'Amaya Perera',
          status: StudentParticipationStatus.participated,
          notes: 'Participated eagerly in morning song and helped spin the weather wheel.',
        ),
        'child_3': const StudentParticipationEntry(
          studentId: 'child_3',
          studentName: 'Liam Fernando',
          status: StudentParticipationStatus.participated,
          notes: 'Shared what he had for breakfast and smiled throughout circle time.',
        ),
        'child_4': const StudentParticipationEntry(
          studentId: 'child_4',
          studentName: 'Chloe De Silva',
          status: StudentParticipationStatus.didNotParticipate,
          notes: 'Chose quiet book reading in cozy corner; joined for ending rhyme.',
        ),
        'child_5': const StudentParticipationEntry(
          studentId: 'child_5',
          studentName: 'Ethan Jayawardena',
          status: StudentParticipationStatus.participated,
        ),
        'child_6': const StudentParticipationEntry(
          studentId: 'child_6',
          studentName: 'Sophia Wijesinghe',
          status: StudentParticipationStatus.participated,
        ),
        'child_7': const StudentParticipationEntry(
          studentId: 'child_7',
          studentName: 'Aiden Perera',
          status: StudentParticipationStatus.partiallyParticipated,
          notes: 'Joined after 10 minutes of quiet observation.',
        ),
      },
      isPublished: true,
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    ClassroomActivityRecord(
      id: 'act_rec_002',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      title: 'Finger Painting & Color Mixing',
      date: DateTime.now(),
      startTime: '10:30 AM',
      endTime: '11:15 AM',
      category: 'Creative Arts',
      description:
          'Exploration of non-toxic washable finger paints, textured sea sponges, and brush strokes on large kraft paper.',
      learningObjectives: const ['Creativity', 'Fine Motor Skills'],
      materialsUsed: 'Washable tempera paint, easel rolls, textured sponges, smocks',
      teacherNotes:
          'Children mixed yellow and red to discover vibrant orange hues. Delighted tactile play.',
      photos: [
        PresetActivityPhotos.availablePhotos[0], // Finger painting
      ],
      studentParticipations: {
        'child_1': const StudentParticipationEntry(
          studentId: 'child_1',
          studentName: 'Amaya Perera',
          status: StudentParticipationStatus.participated,
          notes: 'Created multi-colored spiral handprints with yellow and blue paints.',
        ),
        'child_3': const StudentParticipationEntry(
          studentId: 'child_3',
          studentName: 'Liam Fernando',
          status: StudentParticipationStatus.participated,
        ),
        'child_4': const StudentParticipationEntry(
          studentId: 'child_4',
          studentName: 'Chloe De Silva',
          status: StudentParticipationStatus.partiallyParticipated,
          notes: 'Preferred painting with sponge dabber rather than bare fingers.',
        ),
        'child_5': const StudentParticipationEntry(
          studentId: 'child_5',
          studentName: 'Ethan Jayawardena',
          status: StudentParticipationStatus.participated,
        ),
      },
      isPublished: true,
      createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      updatedAt: DateTime.now().subtract(const Duration(hours: 1)),
    ),
    ClassroomActivityRecord(
      id: 'act_rec_003',
      classroomId: 'class_1',
      classroomName: 'Little Explorers',
      title: 'Wooden Block Castle Architecture',
      date: DateTime.now(),
      startTime: '01:30 PM',
      endTime: '02:15 PM',
      category: 'Learning',
      description:
          'Collaborative spatial building with natural beechwood blocks, arches, and balancing cylinders.',
      learningObjectives: const ['Problem-Solving', 'Fine Motor Skills', 'Social Interaction'],
      materialsUsed: 'Natural beechwood building blocks, soft carpet mats',
      teacherNotes:
          'Children negotiated tower height and collaborated on building a roadway together.',
      photos: [
        PresetActivityPhotos.availablePhotos[4], // Wooden blocks
      ],
      studentParticipations: const {},
      isPublished: false, // Private Draft
      createdAt: DateTime.now().subtract(const Duration(minutes: 30)),
      updatedAt: DateTime.now().subtract(const Duration(minutes: 30)),
    ),
  ];

  List<ClassroomActivityRecord> get classroomActivities =>
      List.unmodifiable(_classroomActivities);

  List<ClassroomActivityRecord> getActivitiesForClassroom(String classroomId) {
    return _classroomActivities
        .where((act) => act.classroomId == classroomId)
        .toList();
  }

  ClassroomActivityRecord? getActivityById(String id) {
    try {
      return _classroomActivities.firstWhere((act) => act.id == id);
    } catch (_) {
      return null;
    }
  }

  void saveClassroomActivity(ClassroomActivityRecord record) {
    final existingIndex =
        _classroomActivities.indexWhere((act) => act.id == record.id);
    if (existingIndex >= 0) {
      _classroomActivities[existingIndex] = record.copyWith(
        updatedAt: DateTime.now(),
      );
    } else {
      _classroomActivities.insert(0, record);
    }
    notifyListeners();
  }

  void deleteClassroomActivity(String id) {
    _classroomActivities.removeWhere((act) => act.id == id);
    notifyListeners();
  }

  void toggleActivityPublishStatus(String id) {
    final index = _classroomActivities.indexWhere((act) => act.id == id);
    if (index >= 0) {
      final current = _classroomActivities[index];
      _classroomActivities[index] = current.copyWith(
        isPublished: !current.isPublished,
        updatedAt: DateTime.now(),
      );
      notifyListeners();
    }
  }
}

