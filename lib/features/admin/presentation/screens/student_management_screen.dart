import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';
import '../widgets/confirmation_dialog.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/form_text_field.dart';
import '../widgets/form_validation_message.dart';
import '../widgets/search_filter_bar.dart';
import '../widgets/student_management_card.dart';
import 'fee_management_screen.dart';

class StudentManagementScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const StudentManagementScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  State<StudentManagementScreen> createState() => _StudentManagementScreenState();
}

class _StudentManagementScreenState extends State<StudentManagementScreen> {
  final repo = AdminRepository.instance;
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilterId = 'all';
  String _selectedClassroomId = 'all';
  String _sortBy = 'Name (A-Z)';

  @override
  void initState() {
    super.initState();
    repo.addListener(_onRepoChanged);
  }

  @override
  void dispose() {
    repo.removeListener(_onRepoChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  StudentEnrollmentStatus? get _currentStatusFilter {
    if (_selectedFilterId == 'active') return StudentEnrollmentStatus.active;
    if (_selectedFilterId == 'pending') return StudentEnrollmentStatus.pending;
    if (_selectedFilterId == 'inactive') return StudentEnrollmentStatus.inactive;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final students = repo.getFilteredStudents(
      query: _searchController.text,
      status: _currentStatusFilter,
      classroomId: _selectedClassroomId,
      sortBy: _sortBy,
    );

    final filterOptions = [
      FilterOption(id: 'all', label: 'All', count: repo.totalStudentsCount),
      FilterOption(id: 'active', label: 'Active', count: repo.activeStudentsCount),
      FilterOption(id: 'pending', label: 'Pending', count: repo.pendingStudentsCount),
      FilterOption(id: 'inactive', label: 'Archived', count: repo.inactiveStudentsCount),
    ];

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search & Filter Bar
              SearchFilterBar(
                searchHint: 'Search students, parent, ID...',
                searchController: _searchController,
                onSearchChanged: (_) => setState(() {}),
                onClearSearch: () => setState(() {}),
                filterOptions: filterOptions,
                selectedFilterId: _selectedFilterId,
                onFilterSelected: (id) => setState(() => _selectedFilterId = id),
                trailingAction: _buildSortMenu(),
              ),

              const SizedBox(height: 12),

              // Classroom Quick Filter Row
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(
                        'All Rooms',
                        style: AdminTextStyles.badge(
                          color: _selectedClassroomId == 'all' ? Colors.white : AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      selected: _selectedClassroomId == 'all',
                      onSelected: (_) => setState(() => _selectedClassroomId = 'all'),
                      selectedColor: AppColors.skyBlueDark,
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    ...repo.classrooms.map((cls) {
                      final isSelected = _selectedClassroomId == cls.id;
                      final count = repo.getStudentCountInClassroom(cls.id);
                      return Padding(
                        padding: const EdgeInsets.only(left: 6.0),
                        child: ChoiceChip(
                          label: Text(
                            '${cls.emoji} ${cls.name} ($count)',
                            style: AdminTextStyles.badge(
                              color: isSelected ? Colors.white : AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          selected: isSelected,
                          onSelected: (_) => setState(() => _selectedClassroomId = cls.id),
                          selectedColor: AppColors.skyBlueDark,
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Results count header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Showing ${students.length} student${students.length == 1 ? '' : 's'}',
                    style: AdminTextStyles.caption(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    'Sorting: $_sortBy',
                    style: AdminTextStyles.caption(fontSize: 11.5),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Student List or Empty State
              Expanded(
                child: students.isEmpty
                    ? EmptyStateWidget(
                        title: 'No Students Found',
                        description: _searchController.text.isNotEmpty
                            ? 'No students matched "${_searchController.text}". Try clearing filters.'
                            : 'No student records in this category.',
                        actionLabel: 'Register New Student',
                        onAction: () => _openStudentForm(context),
                      )
                    : ListView.builder(
                        itemCount: students.length,
                        itemBuilder: (ctx, i) {
                          final student = students[i];
                          return StudentManagementCard(
                            student: student,
                            onTap: () => _showStudentDetails(context, student),
                            onEdit: () => _openStudentForm(context, student: student),
                            onManageFees: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => FeeManagementScreen(
                                    showBackButton: true,
                                    initialStudentId: student.id,
                                  ),
                                ),
                              );
                            },
                            onToggleStatus: () => repo.toggleStudentStatus(student.id),
                            onDelete: () => _confirmDeleteStudent(context, student),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'register_student_fab',
        backgroundColor: AppColors.primarySkyBlue,
        foregroundColor: AppColors.primaryText,
        elevation: 3,
        onPressed: () => _openStudentForm(context),
        icon: const Icon(Icons.person_add_rounded),
        label: Text(
          'Register Student',
          style: AdminTextStyles.button(color: AppColors.primaryText, fontSize: 14),
        ),
      ),
    );
  }

  Widget _buildSortMenu() {
    return PopupMenuButton<String>(
      icon: Container(
        height: 46,
        width: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: const Icon(Icons.sort_rounded, color: AppColors.primaryText, size: 20),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (val) => setState(() => _sortBy = val),
      itemBuilder: (ctx) => [
        const PopupMenuItem(value: 'Name (A-Z)', child: Text('Name (A-Z)')),
        const PopupMenuItem(value: 'Name (Z-A)', child: Text('Name (Z-A)')),
        const PopupMenuItem(value: 'Recent Enrollment', child: Text('Recent Enrollment')),
        const PopupMenuItem(value: 'Age', child: Text('Age')),
      ],
    );
  }

  // --- STUDENT DETAILS MODAL ---
  void _showStudentDetails(BuildContext context, AdminStudentModel student) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Column(
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: AppColors.peachLight,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.accentPeach.withValues(alpha: 0.6),
                                  width: 2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                student.avatarEmoji,
                                style: const TextStyle(fontSize: 38),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              student.fullName,
                              style: AdminTextStyles.welcomeHeading(fontSize: 22),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'ID: ${student.studentDisplayId} • ${student.status.label}',
                              style: AdminTextStyles.badge(color: AppColors.skyBlueDark),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Divider(color: AppColors.cardBorder),
                      const SizedBox(height: 14),
                      _buildDetailRow('Classroom', '${student.classroomName} (ID: ${student.classroomId})'),
                      _buildDetailRow('Date of Birth', '${student.formattedDOB} (${student.age} years old)'),
                      _buildDetailRow('Gender', student.gender),
                      _buildDetailRow('Blood Group', student.bloodGroup),
                      _buildDetailRow('Parent / Guardian', student.parentName),
                      _buildDetailRow('Parent Phone', student.parentPhone),
                      _buildDetailRow('Parent Email', student.parentEmail.isNotEmpty ? student.parentEmail : 'None on file'),
                      _buildDetailRow('Emergency Contact', student.emergencyContact),
                      _buildDetailRow('Enrollment Date', student.formattedEnrollmentDate),
                      _buildDetailRow('Allergies & Dietary', student.allergiesDietary.join(', ')),
                      if (student.notes.isNotEmpty) _buildDetailRow('Admin Notes', student.notes),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.skyBlueDark,
                                side: const BorderSide(color: AppColors.skyBlueDark),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                _openStudentForm(context, student: student);
                              },
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Edit Student'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primarySkyBlue,
                                foregroundColor: AppColors.primaryText,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => FeeManagementScreen(
                                      showBackButton: true,
                                      initialStudentId: student.id,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.receipt_long_rounded, size: 18),
                              label: const Text('Fee Ledger'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: AdminTextStyles.caption(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AdminTextStyles.bodyMedium(
                fontSize: 13.5,
                color: AppColors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- ADD / EDIT STUDENT MODAL FORM ---
  void _openStudentForm(BuildContext context, {AdminStudentModel? student}) {
    final isEditing = student != null;
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(text: student?.fullName ?? '');
    final parentNameController = TextEditingController(text: student?.parentName ?? '');
    final parentPhoneController = TextEditingController(text: student?.parentPhone ?? '');
    final parentEmailController = TextEditingController(text: student?.parentEmail ?? '');
    final emergencyController = TextEditingController(text: student?.emergencyContact ?? '');
    final allergiesController = TextEditingController(text: student?.allergiesDietary.join(', ') ?? '');
    final notesController = TextEditingController(text: student?.notes ?? '');

    DateTime selectedDOB = student?.dateOfBirth ?? DateTime(2022, 5, 10);
    String selectedGender = student?.gender ?? 'Girl';
    String selectedClassroomId = student?.classroomId ?? repo.classrooms.first.id;
    StudentEnrollmentStatus selectedStatus = student?.status ?? StudentEnrollmentStatus.active;
    String? formError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final selectedClass = repo.getClassroomById(selectedClassroomId);
            final enrolledInClass = repo.getStudentCountInClassroom(selectedClassroomId);
            final capacity = selectedClass?.capacity ?? 0;
            final isClassFull = enrolledInClass >= capacity &&
                (!isEditing || student.classroomId != selectedClassroomId);

            return Container(
              height: MediaQuery.of(context).size.height * 0.9,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isEditing ? 'Edit Student Details' : 'Register New Student',
                          style: AdminTextStyles.welcomeHeading(fontSize: 19),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(
                        left: 20,
                        right: 20,
                        top: 16,
                        bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                      ),
                      child: Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (formError != null)
                              FormValidationMessage(
                                message: formError!,
                                onDismiss: () => setModalState(() => formError = null),
                              ),

                            // Full Name
                            FormTextField(
                              label: 'Student Full Name',
                              hint: 'e.g. Amaya Perera',
                              controller: nameController,
                              isRequired: true,
                              prefixIcon: Icons.badge_outlined,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Student full name is required.';
                                }
                                if (val.trim().length < 3) {
                                  return 'Name must be at least 3 characters.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            // Date of Birth & Gender Row
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Date of Birth *',
                                        style: AdminTextStyles.formLabel(fontSize: 13.5),
                                      ),
                                      const SizedBox(height: 6),
                                      InkWell(
                                        onTap: () async {
                                          final picked = await showDatePicker(
                                            context: context,
                                            initialDate: selectedDOB,
                                            firstDate: DateTime(2018),
                                            lastDate: DateTime.now(),
                                          );
                                          if (picked != null) {
                                            setModalState(() => selectedDOB = picked);
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                          decoration: BoxDecoration(
                                            border: Border.all(color: AppColors.cardBorder),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '${selectedDOB.year}-${selectedDOB.month.toString().padLeft(2, '0')}-${selectedDOB.day.toString().padLeft(2, '0')}',
                                                style: AdminTextStyles.formText(),
                                              ),
                                              const Icon(Icons.calendar_month_outlined, size: 18, color: AppColors.textSecondary),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Gender',
                                        style: AdminTextStyles.formLabel(fontSize: 13.5),
                                      ),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<String>(
                                        initialValue: selectedGender,
                                        style: AdminTextStyles.formText(),
                                        decoration: InputDecoration(
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(12),
                                            borderSide: const BorderSide(color: AppColors.cardBorder),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(12),
                                            borderSide: const BorderSide(color: AppColors.cardBorder),
                                          ),
                                        ),
                                        items: const [
                                          DropdownMenuItem(value: 'Girl', child: Text('Girl 👧')),
                                          DropdownMenuItem(value: 'Boy', child: Text('Boy 👦')),
                                          DropdownMenuItem(value: 'Other', child: Text('Other 🧒')),
                                        ],
                                        onChanged: (val) {
                                          if (val != null) setModalState(() => selectedGender = val);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // Classroom Selection with live capacity indicator
                            Text(
                              'Assigned Classroom *',
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: selectedClassroomId,
                              style: AdminTextStyles.formText(),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: AppColors.cardBorder),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: AppColors.cardBorder),
                                ),
                              ),
                              items: repo.classrooms.map((c) {
                                final count = repo.getStudentCountInClassroom(c.id);
                                return DropdownMenuItem(
                                  value: c.id,
                                  child: Text(
                                    '${c.emoji} ${c.name} ($count/${c.capacity} enrolled)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setModalState(() {
                                    selectedClassroomId = val;
                                    formError = null;
                                  });
                                }
                              },
                            ),
                            if (isClassFull)
                              Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(
                                  'Warning: Classroom is at max capacity ($capacity students).',
                                  style: AdminTextStyles.caption(color: AppColors.error),
                                ),
                              ),

                            const SizedBox(height: 14),

                            // Parent / Guardian Information
                            FormTextField(
                              label: 'Parent / Guardian Full Name',
                              hint: 'e.g. Mr. Sunil Perera',
                              controller: parentNameController,
                              isRequired: true,
                              prefixIcon: Icons.person_outline,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Parent/guardian name is required.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: FormTextField(
                                    label: 'Parent Phone',
                                    hint: '+94 77 123 4567',
                                    controller: parentPhoneController,
                                    isRequired: true,
                                    keyboardType: TextInputType.phone,
                                    prefixIcon: Icons.phone_outlined,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Phone is required.';
                                      }
                                      if (val.trim().length < 8) {
                                        return 'Invalid phone number.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FormTextField(
                                    label: 'Emergency Contact',
                                    hint: '+94 77 987 6543',
                                    controller: emergencyController,
                                    isRequired: true,
                                    keyboardType: TextInputType.phone,
                                    prefixIcon: Icons.emergency_outlined,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Emergency contact required.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Parent Email (Optional)',
                              hint: 'parent@example.com',
                              controller: parentEmailController,
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: Icons.email_outlined,
                              validator: (val) {
                                if (val != null && val.trim().isNotEmpty && !val.contains('@')) {
                                  return 'Enter a valid email address.';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Allergies & Dietary Restrictions',
                              hint: 'e.g. Peanuts, Gluten sensitivity, Dairy-free',
                              controller: allergiesController,
                              prefixIcon: Icons.health_and_safety_outlined,
                            ),

                            const SizedBox(height: 14),

                            // Enrollment Status Dropdown
                            Text(
                              'Enrollment Status',
                              style: AdminTextStyles.formLabel(fontSize: 13.5),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<StudentEnrollmentStatus>(
                              initialValue: selectedStatus,
                              style: AdminTextStyles.formText(),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: AppColors.cardBorder),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: StudentEnrollmentStatus.active,
                                  child: Text('Active Enrollment'),
                                ),
                                DropdownMenuItem(
                                  value: StudentEnrollmentStatus.pending,
                                  child: Text('Pending Approval'),
                                ),
                                DropdownMenuItem(
                                  value: StudentEnrollmentStatus.inactive,
                                  child: Text('Archived / Inactive'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) setModalState(() => selectedStatus = val);
                              },
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Administrative Notes',
                              hint: 'Special routine, nap preferences, etc.',
                              controller: notesController,
                              maxLines: 2,
                            ),

                            const SizedBox(height: 24),

                            // Submit Button
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primarySkyBlue,
                                  foregroundColor: AppColors.primaryText,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  elevation: 0,
                                ),
                                onPressed: () {
                                  if (!formKey.currentState!.validate()) return;

                                  final classroom = repo.getClassroomById(selectedClassroomId);
                                  if (classroom == null) {
                                    setModalState(() => formError = 'Invalid classroom selected.');
                                    return;
                                  }

                                  final allergies = allergiesController.text
                                      .split(',')
                                      .map((e) => e.trim())
                                      .where((e) => e.isNotEmpty)
                                      .toList();

                                  if (isEditing) {
                                    final updated = student.copyWith(
                                      fullName: nameController.text.trim(),
                                      dateOfBirth: selectedDOB,
                                      gender: selectedGender,
                                      classroomId: classroom.id,
                                      classroomName: classroom.name,
                                      parentName: parentNameController.text.trim(),
                                      parentPhone: parentPhoneController.text.trim(),
                                      parentEmail: parentEmailController.text.trim(),
                                      emergencyContact: emergencyController.text.trim(),
                                      allergiesDietary: allergies,
                                      status: selectedStatus,
                                      notes: notesController.text.trim(),
                                    );

                                    final err = repo.updateStudent(updated);
                                    if (err != null) {
                                      setModalState(() => formError = err);
                                      return;
                                    }
                                  } else {
                                    final newId = 'child_${DateTime.now().millisecondsSinceEpoch}';
                                    final displayId = 'SN-${(repo.totalStudentsCount + 1).toString().padLeft(3, '0')}';
                                    final newStudent = AdminStudentModel(
                                      id: newId,
                                      studentDisplayId: displayId,
                                      fullName: nameController.text.trim(),
                                      dateOfBirth: selectedDOB,
                                      gender: selectedGender,
                                      parentGuardianId: 'guardian_${DateTime.now().millisecondsSinceEpoch}',
                                      parentName: parentNameController.text.trim(),
                                      parentPhone: parentPhoneController.text.trim(),
                                      parentEmail: parentEmailController.text.trim(),
                                      classroomId: classroom.id,
                                      classroomName: classroom.name,
                                      enrollmentDate: DateTime.now(),
                                      status: selectedStatus,
                                      emergencyContact: emergencyController.text.trim(),
                                      allergiesDietary: allergies,
                                      avatarEmoji: selectedGender == 'Girl' ? '👧' : '👦',
                                      notes: notesController.text.trim(),
                                    );

                                    final err = repo.addStudent(newStudent);
                                    if (err != null) {
                                      setModalState(() => formError = err);
                                      return;
                                    }
                                  }

                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEditing
                                            ? 'Updated ${nameController.text} successfully.'
                                            : 'Registered ${nameController.text} successfully.',
                                      ),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                },
                                child: Text(
                                  isEditing ? 'Save Changes' : 'Complete Registration',
                                  style: AdminTextStyles.button(color: AppColors.primaryText, fontSize: 15),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --- DELETE CONFIRMATION ---
  void _confirmDeleteStudent(BuildContext context, AdminStudentModel student) async {
    final messenger = ScaffoldMessenger.of(context);
    final activeInvoices = repo.fees.where((f) => f.studentId == student.id && f.outstandingAmount > 0).toList();

    final result = await ConfirmationDialog.show(
      context,
      title: 'Remove Student Record?',
      message: 'Are you sure you want to remove "${student.fullName}" from the nursery records?',
      consequenceWarning: activeInvoices.isNotEmpty
          ? 'Notice: Student has ${activeInvoices.length} outstanding fee invoice(s). To maintain financial integrity, the record will be archived instead of deleted.'
          : 'This will remove the student from classroom "${student.classroomName}".',
      confirmLabel: activeInvoices.isNotEmpty ? 'Archive Record' : 'Delete Student',
      confirmColor: activeInvoices.isNotEmpty ? AppColors.yellowDark : AppColors.error,
    );

    if (result == true && mounted) {
      final err = repo.deleteStudent(student.id);
      if (err != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(activeInvoices.isNotEmpty
                ? 'Archived ${student.fullName} safely.'
                : 'Deleted ${student.fullName}.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }
}
