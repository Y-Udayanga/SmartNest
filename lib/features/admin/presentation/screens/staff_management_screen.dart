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
import '../widgets/staff_management_card.dart';

class StaffManagementScreen extends StatefulWidget {
  final bool showAppBarBackButton;

  const StaffManagementScreen({
    super.key,
    this.showAppBarBackButton = false,
  });

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  final repo = AdminRepository.instance;
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilterId = 'all';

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

  StaffJobRole? get _currentRoleFilter {
    if (_selectedFilterId == 'lead') return StaffJobRole.leadTeacher;
    if (_selectedFilterId == 'assistant') return StaffJobRole.assistantTeacher;
    if (_selectedFilterId == 'nurse') return StaffJobRole.nurseryNurse;
    return null;
  }

  StaffEmploymentStatus? get _currentStatusFilter {
    if (_selectedFilterId == 'active') return StaffEmploymentStatus.active;
    if (_selectedFilterId == 'onLeave') return StaffEmploymentStatus.onLeave;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final staffList = repo.getFilteredStaff(
      query: _searchController.text,
      role: _currentRoleFilter,
      status: _currentStatusFilter,
    );

    final filterOptions = [
      FilterOption(id: 'all', label: 'All Staff', count: repo.totalStaffCount),
      FilterOption(id: 'active', label: 'Active', count: repo.activeStaffCount),
      FilterOption(id: 'lead', label: 'Lead Teachers', count: repo.leadTeachersCount),
      FilterOption(
        id: 'assistant',
        label: 'Assistants',
        count: repo.staff.where((s) => s.jobRole == StaffJobRole.assistantTeacher).length,
      ),
      FilterOption(
        id: 'nurse',
        label: 'Health & Nursing',
        count: repo.staff.where((s) => s.jobRole == StaffJobRole.nurseryNurse).length,
      ),
      FilterOption(
        id: 'onLeave',
        label: 'On Leave',
        count: repo.staff.where((s) => s.employmentStatus == StaffEmploymentStatus.onLeave).length,
      ),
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
                searchHint: 'Search staff by name, role, email...',
                searchController: _searchController,
                onSearchChanged: (_) => setState(() {}),
                onClearSearch: () => setState(() {}),
                filterOptions: filterOptions,
                selectedFilterId: _selectedFilterId,
                onFilterSelected: (id) => setState(() => _selectedFilterId = id),
              ),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Showing ${staffList.length} staff member${staffList.length == 1 ? '' : 's'}',
                    style: AdminTextStyles.caption(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    'Staff-Child Ratio: ${repo.staffToChildRatio}',
                    style: AdminTextStyles.caption(
                      fontWeight: FontWeight.w600,
                      color: AppColors.mintGreenDark,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Expanded(
                child: staffList.isEmpty
                    ? EmptyStateWidget(
                        title: 'No Staff Records',
                        description: _searchController.text.isNotEmpty
                            ? 'No staff members matched "${_searchController.text}".'
                            : 'No staff registered in this category.',
                        actionLabel: 'Add Staff Member',
                        onAction: () => _openStaffForm(context),
                      )
                    : ListView.builder(
                        itemCount: staffList.length,
                        itemBuilder: (ctx, i) {
                          final stf = staffList[i];
                          return StaffManagementCard(
                            staff: stf,
                            onTap: () => _showStaffDetails(context, stf),
                            onEdit: () => _openStaffForm(context, staff: stf),
                            onToggleStatus: () {
                              final newStatus = stf.employmentStatus == StaffEmploymentStatus.active
                                  ? StaffEmploymentStatus.onLeave
                                  : StaffEmploymentStatus.active;
                              repo.updateStaff(stf.copyWith(employmentStatus: newStatus));
                            },
                            onDelete: () => _confirmDeleteStaff(context, stf),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_staff_fab',
        backgroundColor: AppColors.primarySkyBlue,
        foregroundColor: AppColors.primaryText,
        elevation: 3,
        onPressed: () => _openStaffForm(context),
        icon: const Icon(Icons.person_add_alt_rounded),
        label: Text(
          'Add Staff',
          style: AdminTextStyles.button(color: AppColors.primaryText, fontSize: 14),
        ),
      ),
    );
  }

  // --- STAFF DETAILS MODAL ---
  void _showStaffDetails(BuildContext context, AdminStaffModel staff) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.8,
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
                                color: AppColors.lavenderLight,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.lavender.withValues(alpha: 0.6),
                                  width: 2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                staff.avatarEmoji,
                                style: const TextStyle(fontSize: 38),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${staff.title} ${staff.fullName}',
                              style: AdminTextStyles.welcomeHeading(fontSize: 22),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${staff.jobRole.label} • ${staff.staffDisplayId}',
                              style: AdminTextStyles.badge(color: AppColors.skyBlueDark),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Divider(color: AppColors.cardBorder),
                      const SizedBox(height: 14),
                      _buildDetailRow('Email', staff.email),
                      _buildDetailRow('Phone', staff.phone),
                      _buildDetailRow('Status', staff.employmentStatus.label),
                      _buildDetailRow('Experience', '${staff.yearsOfExperience} Years'),
                      _buildDetailRow('Joining Date', staff.formattedJoiningDate),
                      _buildDetailRow(
                        'Assigned Classrooms',
                        staff.assignedClassroomNames.isNotEmpty
                            ? staff.assignedClassroomNames.join(', ')
                            : 'None',
                      ),
                      if (staff.qualifications.isNotEmpty)
                        _buildDetailRow('Qualifications', staff.qualifications.join(', ')),
                      if (staff.bio.isNotEmpty)
                        _buildDetailRow('Educator Bio', staff.bio),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.skyBlueDark,
                            side: const BorderSide(color: AppColors.skyBlueDark),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _openStaffForm(context, staff: staff);
                          },
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit Staff Information'),
                        ),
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
              style: AdminTextStyles.bodyMedium(fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }

  // --- ADD / EDIT STAFF FORM ---
  void _openStaffForm(BuildContext context, {AdminStaffModel? staff}) {
    final isEditing = staff != null;
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(text: staff?.fullName ?? '');
    final titleController = TextEditingController(text: staff?.title ?? 'Ms.');
    final emailController = TextEditingController(text: staff?.email ?? '');
    final phoneController = TextEditingController(text: staff?.phone ?? '');
    final expController = TextEditingController(text: (staff?.yearsOfExperience ?? 4).toString());
    final qualificationsController = TextEditingController(text: staff?.qualifications.join(', ') ?? '');
    final bioController = TextEditingController(text: staff?.bio ?? '');

    StaffJobRole selectedRole = staff?.jobRole ?? StaffJobRole.leadTeacher;
    StaffEmploymentStatus selectedStatus = staff?.employmentStatus ?? StaffEmploymentStatus.active;
    List<String> selectedClassIds = List.from(staff?.assignedClassroomIds ?? []);
    String? formError;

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
                          isEditing ? 'Edit Staff Profile' : 'Add Staff Member',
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

                            Row(
                              children: [
                                SizedBox(
                                  width: 85,
                                  child: FormTextField(
                                    label: 'Title',
                                    hint: 'Ms./Mr.',
                                    controller: titleController,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FormTextField(
                                    label: 'Full Name',
                                    hint: 'e.g. Nethmi Perera',
                                    controller: nameController,
                                    isRequired: true,
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Staff full name is required.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            Text('Role *', style: AdminTextStyles.formLabel(fontSize: 13.5)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<StaffJobRole>(
                              initialValue: selectedRole,
                              style: AdminTextStyles.formText(),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: AppColors.cardBorder),
                                ),
                              ),
                              items: StaffJobRole.values.map((r) {
                                return DropdownMenuItem(value: r, child: Text(r.label));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setModalState(() => selectedRole = val);
                              },
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Email Address',
                              hint: 'name@smartnest.lk',
                              controller: emailController,
                              isRequired: true,
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: Icons.email_outlined,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return 'Email is required.';
                                if (!val.contains('@') || !val.contains('.')) return 'Valid email is required.';
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Contact Phone',
                              hint: '+94 77 123 4567',
                              controller: phoneController,
                              isRequired: true,
                              keyboardType: TextInputType.phone,
                              prefixIcon: Icons.phone_outlined,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return 'Phone is required.';
                                return null;
                              },
                            ),

                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: FormTextField(
                                    label: 'Years of Experience',
                                    hint: 'e.g. 5',
                                    controller: expController,
                                    keyboardType: TextInputType.number,
                                    prefixIcon: Icons.work_history_outlined,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Status', style: AdminTextStyles.formLabel(fontSize: 13.5)),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<StaffEmploymentStatus>(
                                        initialValue: selectedStatus,
                                        style: AdminTextStyles.formText(),
                                        decoration: InputDecoration(
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(12),
                                            borderSide: const BorderSide(color: AppColors.cardBorder),
                                          ),
                                        ),
                                        items: StaffEmploymentStatus.values.map((s) {
                                          return DropdownMenuItem(value: s, child: Text(s.label));
                                        }).toList(),
                                        onChanged: (val) {
                                          if (val != null) setModalState(() => selectedStatus = val);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            Text('Assigned Classrooms', style: AdminTextStyles.formLabel(fontSize: 13.5)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: repo.classrooms.map((cls) {
                                final isSelected = selectedClassIds.contains(cls.id);
                                return FilterChip(
                                  label: Text('${cls.emoji} ${cls.name}'),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    setModalState(() {
                                      if (selected) {
                                        selectedClassIds.add(cls.id);
                                      } else {
                                        selectedClassIds.remove(cls.id);
                                      }
                                    });
                                  },
                                  selectedColor: AppColors.skyBlueDark,
                                  labelStyle: TextStyle(
                                    color: isSelected ? Colors.white : AppColors.primaryText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                );
                              }).toList(),
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Qualifications & Degrees',
                              hint: 'Diploma in Early Childhood, First Aid Certified',
                              controller: qualificationsController,
                              prefixIcon: Icons.school_outlined,
                            ),

                            const SizedBox(height: 14),

                            FormTextField(
                              label: 'Bio / Specialization Notes',
                              hint: 'Play-based learning, sensory motor milestone guide...',
                              controller: bioController,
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

                                  final assignedNames = selectedClassIds
                                      .map((id) => repo.getClassroomById(id)?.name)
                                      .whereType<String>()
                                      .toList();

                                  final qualifications = qualificationsController.text
                                      .split(',')
                                      .map((e) => e.trim())
                                      .where((e) => e.isNotEmpty)
                                      .toList();

                                  final years = int.tryParse(expController.text.trim()) ?? 0;

                                  if (isEditing) {
                                    final updated = staff.copyWith(
                                      fullName: nameController.text.trim(),
                                      title: titleController.text.trim(),
                                      jobRole: selectedRole,
                                      email: emailController.text.trim(),
                                      phone: phoneController.text.trim(),
                                      yearsOfExperience: years,
                                      employmentStatus: selectedStatus,
                                      assignedClassroomIds: selectedClassIds,
                                      assignedClassroomNames: assignedNames,
                                      qualifications: qualifications,
                                      bio: bioController.text.trim(),
                                    );

                                    final err = repo.updateStaff(updated);
                                    if (err != null) {
                                      setModalState(() => formError = err);
                                      return;
                                    }
                                  } else {
                                    final newId = 'staff_${DateTime.now().millisecondsSinceEpoch}';
                                    final displayId = 'STF-${(repo.totalStaffCount + 1).toString().padLeft(3, '0')}';
                                    final newStaff = AdminStaffModel(
                                      id: newId,
                                      staffDisplayId: displayId,
                                      fullName: nameController.text.trim(),
                                      title: titleController.text.trim(),
                                      jobRole: selectedRole,
                                      email: emailController.text.trim(),
                                      phone: phoneController.text.trim(),
                                      joiningDate: DateTime.now(),
                                      yearsOfExperience: years,
                                      employmentStatus: selectedStatus,
                                      assignedClassroomIds: selectedClassIds,
                                      assignedClassroomNames: assignedNames,
                                      qualifications: qualifications,
                                      bio: bioController.text.trim(),
                                    );

                                    final err = repo.addStaff(newStaff);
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
                                            ? 'Updated ${nameController.text} profile.'
                                            : 'Added ${nameController.text} to staff directory.',
                                      ),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                },
                                child: Text(
                                  isEditing ? 'Save Staff Profile' : 'Save Staff Member',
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
  void _confirmDeleteStaff(BuildContext context, AdminStaffModel staff) async {
    final messenger = ScaffoldMessenger.of(context);
    final activeRooms = repo.classrooms.where((c) => c.leadTeacherId == staff.id).toList();

    final result = await ConfirmationDialog.show(
      context,
      title: 'Remove Staff Member?',
      message: 'Are you sure you want to remove "${staff.title} ${staff.fullName}" from the staff directory?',
      consequenceWarning: activeRooms.isNotEmpty
          ? 'Warning: Assigned as Lead Teacher in "${activeRooms.first.name}". Staff member will be marked as Inactive instead of permanently deleting.'
          : 'This will remove the educator profile from all assigned rooms.',
      confirmLabel: activeRooms.isNotEmpty ? 'Deactivate Staff' : 'Delete Staff',
      confirmColor: activeRooms.isNotEmpty ? AppColors.yellowDark : AppColors.error,
    );

    if (result == true && mounted) {
      final err = repo.deleteStaff(staff.id);
      if (err != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(activeRooms.isNotEmpty
                ? 'Deactivated ${staff.fullName} safely.'
                : 'Removed ${staff.fullName}.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }
}
