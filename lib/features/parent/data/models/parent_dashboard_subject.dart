/// Nursery and classroom scope for the selected child.
///
/// [ChildModel] does not carry these ids. The live repository stores them
/// beside the child it already authorized, and the dashboard never accepts a
/// nursery or classroom id from the screen.
class ParentDashboardSubject {
  const ParentDashboardSubject({
    required this.studentId,
    required this.nurseryId,
    required this.classroomId,
  });

  final String studentId;
  final String nurseryId;
  final String classroomId;
}
