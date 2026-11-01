import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';
import '../widgets/classroom_card.dart';
import '../widgets/confirmation_dialog.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/form_text_field.dart';
import '../widgets/form_validation_message.dart';
import '../widgets/search_filter_bar.dart';

class ClassroomManagementScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const ClassroomManagementScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  State<ClassroomManagementScreen> createState() => _ClassroomManagementScreenState();
}

class _ClassroomManagementScreenState extends State<ClassroomManagementScreen> {
  final repo = AdminRepository.instance;
  final TextEditingController _searchController = TextEditingController();
  String _selectedAgeGroup = 'All Ages';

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

  @override
  Widget build(BuildContext context) {
    final classrooms = repo.getFilteredClassrooms(
      query: _searchController.text,
      ageGroup: _selectedAgeGroup,
    );

    final ageOptions = [
      const FilterOption(id: 'All Ages', label: 'All Ages'),
      const FilterOption(id: '18 - 24 Months', label: '18-24 Mo'),
      const FilterOption(id: '2 - 3 Years', label: '2-3 Yrs'),
      const FilterOption(id: '3 - 4 Years', label: '3-4 Yrs'),
      const FilterOption(id: '4 - 5 Years', label: '4-5 Yrs'),
    ];

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SearchFilterBar(
                searchHint: 'Search classroom name, room #, teacher...',
                searchController: _searchController,
                onSearchChanged: (_) => setState(() {}),
                onClearSearch: () => setState(() {}),
                filterOptions: ageOptions,
                selectedFilterId: _selectedAgeGroup,
                onFilterSelected: (id) => setState(() => _selectedAgeGroup = id),
              ),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${classrooms.length} Classroom${classrooms.length == 1 ? '' : 's'} Configured',
                    style: AdminTextStyles.caption(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    'Total Capacity: ${repo.totalEnrolledInClassrooms} / ${repo.totalCapacity} Seats',
                    style: AdminTextStyles.caption(
                      fontWeight: FontWeight.w600,
                      color: AppColors.yellowDark,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Expanded(
                child: classrooms.isEmpty
                    ? EmptyStateWidget(
                        title: 'No Classrooms Found',
                        description: _searchController.text.isNotEmpty
                            ? 'No classrooms matching "${_searchController.text}".'
                            : 'No classrooms configured for this age group.',
                        actionLabel: 'Create Classroom',
                        onAction: () => _openClassroomForm(context),
                      )
                    : ListView.builder(
                        itemCount: classrooms.length,
                        itemBuilder: (ctx, i) {
                          final cls = classrooms[i];
                          final enrolled = repo.getStudentCountInClassroom(cls.id);
                          return ClassroomCard(
                            classroom: cls,
                            enrolledCount: enrolled,
                            onTap: () => _showClassroomRoster(context, cls),
                            onViewRoster: () => _showClassroomRoster(context, cls),
                            onEdit: () => _openClassroomForm(context, classroom: cls),
                            onDelete: () => _confirmDeleteClassroom(context, cls),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'create_classroom_fab',
        backgroundColor: AppColors.primarySkyBlue,
        foregroundColor: AppColors.primaryText,
        elevation: 3,
        onPressed: () => _openClassroomForm(context),
        icon: const Icon(Icons.add_home_work_rounded),
        label: Text(
          'Create Classroom',
          style: AdminTextStyles.button(color: AppColors.primaryText, fontSize: 14),
        ),
      ),
    );
  }

  // --- CLASSROOM ROSTER MODAL ---
  void _showClassroomRoster(BuildContext context, AdminClassroomModel classroom) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final students = repo.students
            .where((s) => s.classroomId == classroom.id && s.status != StudentEnrollmentStatus.inactive)
            .toList();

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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    Text(classroom.emoji, style: const TextStyle(fontSize: 26)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            classroom.name,
                            style: AdminTextStyles.welcomeHeading(fontSize: 18),
                          ),
                          Text(
                            'Room ${classroom.roomNumber} • ${students.length} / ${classroom.capacity} Enrolled',
                            style: AdminTextStyles.caption(fontSize: 12),
                          ),
                        ],
                      ),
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
                child: students.isEmpty
                    ? const EmptyStateWidget(
                        title: 'No Students Assigned',
                        description: 'No students are currently enrolled in this classroom.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: students.length,
                        separatorBuilder: (_, _) => const Divider(height: 12, color: AppColors.cardBorder),
                        itemBuilder: (c, idx) {
                          final s = students[idx];
                          return ListTile(
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.peachLight,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(s.avatarEmoji, style: const TextStyle(fontSize: 22)),
                            ),
                            title: Text(
                              s.fullName,
                              style: AdminTextStyles.cardTitle(fontSize: 15),
                            ),
                            subtitle: Text(
                              '${s.studentDisplayId} • ${s.age} yrs • Parent: ${s.parentName}',
                              style: AdminTextStyles.caption(fontSize: 12),
                            ),
                            trailing: Text(
                              s.status.label,
                              style: AdminTextStyles.badge(
                                color: s.status == StudentEnrollmentStatus.active
                                    ? AppColors.mintGreenDark
                                    : AppColors.yellowDark,
                                fontSize: 11,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- ADD / EDIT CLASSROOM FORM ---
  void _openClassroomForm(BuildContext context, {AdminClassroomModel? classroom}) {
    final isEditing = classroom != null;
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(text: classroom?.name ?? '');
    final roomNumberController = TextEditingController(text: classroom?.roomNumber ?? '');
    final capacityController = TextEditingController(text: (classroom?.capacity ?? 20).toString());
    final assistantController = TextEditingController(text: classroom?.assistantTeacherName ?? '');
    final scheduleController = TextEditingController(text: classroom?.schedule ?? 'Mon - Fri, 8:00 AM - 1:00 PM');
    final descController = TextEditingController(text: classroom?.description ?? '');

    String selectedEmoji = classroom?.emoji ?? '🌱';
    String selectedAgeGroup = classroom?.ageGroup ?? '3 - 4 Years';
    String selectedLeadTeacherId = classroom?.leadTeacherId ??
        (repo.staff.isNotEmpty ? repo.staff.first.id : '');
    ClassroomStatus selectedStatus = classroom?.status ?? ClassroomStatus.active;
    String? formError;

    final emojiList = ['🌱', '🌿', '☀️', '🌈', '🎨', '🧸', '🌟', '🚀', '🌺', '🦋'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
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
                          isEditing ? 'Edit Classroom' : 'Create Classroom',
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

                            // Emoji Picker
                            Text('Classroom Icon', style: AdminTextStyles.formLabel(fontSize: 13.5)),
                            const SizedBox(height: 6),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: emojiList.map((e) {
                                  final isSelected = e == selectedEmoji;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8.0),
                                    child: InkWell(
                                      onTap: () => setModalState(() => selectedEmoji = e),
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: isSelected ? AppColors.mintGreenLight : const Color(0xFFF7F8FA),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: isSelected ? AppColors.mintGreenDark : AppColors.cardBorder,
                                            width: isSelected ? 2 : 1,
                                          ),
                                        ),
                                        child: Text(e, style: const TextStyle(fontSize: 24)),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Classroom Name',
                              hint: 'e.g. Little Explorers',
                              controller: nameController,
                              isRequired: true,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return 'Classroom name is required.';
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: FormTextField(
                                    label: 'Room Number',
                                    hint: 'e.g. Room 102',
                                    controller: roomNumberController,
                                    isRequired: true,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) return 'Room number is required.';
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FormTextField(
                                    label: 'Total Capacity',
                                    hint: 'e.g. 25',
                                    controller: capacityController,
                                    isRequired: true,
                                    keyboardType: TextInputType.number,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) return 'Capacity required.';
                                      final num = int.tryParse(val.trim());
                                      if (num == null || num <= 0) return 'Must be > 0.';
                                      if (isEditing) {
                                        final enrolled = repo.getStudentCountInClassroom(classroom.id);
                                        if (num < enrolled) {
                                          return 'Min $enrolled (currently enrolled).';
                                        }
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            Text('Age Group *', style: AdminTextStyles.formLabel(fontSize: 13.5)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: selectedAgeGroup,
                              style: AdminTextStyles.formText(),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: AppColors.cardBorder),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(value: '18 - 24 Months', child: Text('18 - 24 Months')),
                                DropdownMenuItem(value: '2 - 3 Years', child: Text('2 - 3 Years (Toddlers)')),
                                DropdownMenuItem(value: '3 - 4 Years', child: Text('3 - 4 Years (Preschool 1)')),
                                DropdownMenuItem(value: '4 - 5 Years', child: Text('4 - 5 Years (Kindergarten / Ready)')),
                              ],
                              onChanged: (val) {
                                if (val != null) setModalState(() => selectedAgeGroup = val);
                              },
                            ),

                            const SizedBox(height: 14),

                            Text('Lead Teacher', style: AdminTextStyles.formLabel(fontSize: 13.5)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: selectedLeadTeacherId.isNotEmpty ? selectedLeadTeacherId : null,
                              style: AdminTextStyles.formText(),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: AppColors.cardBorder),
                                ),
                              ),
                              items: repo.staff.map((s) {
                                return DropdownMenuItem(
                                  value: s.id,
                                  child: Text('${s.title} ${s.fullName} (${s.jobRole.label})'),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setModalState(() => selectedLeadTeacherId = val);
                              },
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Assistant Teacher Name',
                              hint: 'e.g. Ms. Kavindi Silva',
                              controller: assistantController,
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Daily Schedule',
                              hint: 'Mon - Fri, 8:00 AM - 1:00 PM',
                              controller: scheduleController,
                              prefixIcon: Icons.schedule_rounded,
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Pedagogical Description',
                              hint: 'Active learning, sensory play, phonics foundations...',
                              controller: descController,
                              maxLines: 2,
                            ),

                            const SizedBox(height: 24),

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

                                  final leadStaff = repo.getStaffById(selectedLeadTeacherId);
                                  final cap = int.tryParse(capacityController.text.trim()) ?? 20;

                                  if (isEditing) {
                                    final updated = classroom.copyWith(
                                      name: nameController.text.trim(),
                                      roomNumber: roomNumberController.text.trim(),
                                      capacity: cap,
                                      ageGroup: selectedAgeGroup,
                                      emoji: selectedEmoji,
                                      leadTeacherId: selectedLeadTeacherId,
                                      leadTeacherName: leadStaff != null
                                          ? '${leadStaff.title} ${leadStaff.fullName}'
                                          : classroom.leadTeacherName,
                                      assistantTeacherName: assistantController.text.trim(),
                                      schedule: scheduleController.text.trim(),
                                      description: descController.text.trim(),
                                      status: selectedStatus,
                                    );

                                    final err = repo.updateClassroom(updated);
                                    if (err != null) {
                                      setModalState(() => formError = err);
                                      return;
                                    }
                                  } else {
                                    final newId = 'class_${DateTime.now().millisecondsSinceEpoch}';
                                    final newClass = AdminClassroomModel(
                                      id: newId,
                                      name: nameController.text.trim(),
                                      roomNumber: roomNumberController.text.trim(),
                                      capacity: cap,
                                      ageGroup: selectedAgeGroup,
                                      emoji: selectedEmoji,
                                      leadTeacherId: selectedLeadTeacherId,
                                      leadTeacherName: leadStaff != null
                                          ? '${leadStaff.title} ${leadStaff.fullName}'
                                          : 'Staff Assigned',
                                      assistantTeacherName: assistantController.text.trim(),
                                      schedule: scheduleController.text.trim(),
                                      description: descController.text.trim(),
                                      status: selectedStatus,
                                    );

                                    final err = repo.addClassroom(newClass);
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
                                            ? 'Updated ${nameController.text}.'
                                            : 'Created ${nameController.text} successfully.',
                                      ),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                },
                                child: Text(
                                  isEditing ? 'Save Changes' : 'Create Classroom',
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
  void _confirmDeleteClassroom(BuildContext context, AdminClassroomModel classroom) async {
    final messenger = ScaffoldMessenger.of(context);
    final enrolled = repo.getStudentCountInClassroom(classroom.id);

    if (enrolled > 0) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.block, color: AppColors.error),
              const SizedBox(width: 8),
              const Text('Cannot Delete Classroom'),
            ],
          ),
          content: Text(
            'Cannot delete "${classroom.name}" because it currently has $enrolled student(s) enrolled. Please reassign the students to another classroom before deleting this room.',
            style: AdminTextStyles.body(color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final result = await ConfirmationDialog.show(
      context,
      title: 'Delete Classroom?',
      message: 'Are you sure you want to permanently delete "${classroom.name}" (${classroom.roomNumber})?',
      confirmLabel: 'Delete Room',
      confirmColor: AppColors.error,
    );

    if (result == true && mounted) {
      final err = repo.deleteClassroom(classroom.id);
      if (err != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Deleted ${classroom.name}.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }
}
