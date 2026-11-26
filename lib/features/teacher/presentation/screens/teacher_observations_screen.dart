import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/teacher_text_styles.dart';
import '../../../../data/mock/mock_teacher_data.dart';
import '../../../../data/models/child_model.dart';
import '../../../../data/models/child_observation_model.dart';
import '../../../../data/models/classroom_model.dart';
import '../../../../core/theme/smart_nest_palette.dart';

import '../../../../core/localization/app_strings.dart';
class TeacherObservationsScreen extends StatefulWidget {
  final ChildModel? initialStudent;
  final bool showAppBarBackButton;

  const TeacherObservationsScreen({
    super.key,
    this.initialStudent,
    this.showAppBarBackButton = true,
  });

  @override
  State<TeacherObservationsScreen> createState() =>
      _TeacherObservationsScreenState();
}

class _TeacherObservationsScreenState extends State<TeacherObservationsScreen>
    with SingleTickerProviderStateMixin {
  final repo = MockTeacherRepository.instance;

  late TabController _tabController;

  // Selected State
  late ClassroomModel _selectedClassroom;
  late ChildModel _selectedStudent;
  DateTime _selectedDate = DateTime.now();

  // Form Controllers
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  final _recommendationController = TextEditingController();
  final _searchHistoryController = TextEditingController();

  // Categories
  static const List<String> allCategories = [
    'Communication & Language',
    'Creative Expression',
    'Social Interaction',
    'Emotional Expression',
    'Fine Motor Activities',
    'Gross Motor Activities',
    'Early Mathematics',
    'Problem-Solving',
    'Independence',
  ];

  late Set<String> _selectedCategories;
  LearningObservationIndicator _selectedIndicator =
      LearningObservationIndicator.showingConfidence;

  // Associated Activity
  String? _selectedAssociatedActivityId;
  String? _selectedAssociatedActivityTitle;

  // Visibility & Draft
  bool _isParentVisible = false; // Default new observations to private
  bool _isEditing = false;
  String? _editingObservationId;

  // Photo Attachments
  final List<ObservationPhotoAttachment> _attachedPhotos = [];

  // Deterministic AI Assistance State
  bool _showAiCard = false;
  String _aiSuggestedPhrase = '';
  String _aiSuggestedHomeActivity = '';
  List<String> _aiSuggestedInterests = [];

  // History Filter State
  String _historyCategoryFilter = 'All';
  String _historyDateFilter = 'All'; // 'All', 'Today', 'Past 7 Days', 'This Month'
  bool _historySelectedChildOnly = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    repo.addListener(_onRepoUpdated);

    // Initialize Classroom
    final assigned = repo.assignedClassrooms;
    _selectedClassroom = assigned.isNotEmpty ? assigned.first : repo.classrooms.first;

    // Initialize Student
    if (widget.initialStudent != null) {
      _selectedStudent = widget.initialStudent!;
      final matchingClass = repo.classrooms.where(
        (c) => c.name == widget.initialStudent!.className,
      );
      if (matchingClass.isNotEmpty) {
        _selectedClassroom = matchingClass.first;
      }
    } else {
      final students = _getStudentsForClassroom(_selectedClassroom);
      _selectedStudent = students.isNotEmpty ? students.first : repo.allStudents.first;
    }

    _selectedCategories = {'Communication & Language'};
  }

  @override
  void dispose() {
    repo.removeListener(_onRepoUpdated);
    _tabController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    _recommendationController.dispose();
    _searchHistoryController.dispose();
    super.dispose();
  }

  void _onRepoUpdated() {
    if (mounted) setState(() {});
  }

  List<ChildModel> _getStudentsForClassroom(ClassroomModel classroom) {
    return repo.allStudents.where((s) => s.className == classroom.name).toList();
  }

  void _onClassroomChanged(ClassroomModel? classroom) {
    if (classroom == null || classroom.id == _selectedClassroom.id) return;
    setState(() {
      _selectedClassroom = classroom;
      final classStudents = _getStudentsForClassroom(classroom);
      if (classStudents.isNotEmpty) {
        _selectedStudent = classStudents.first;
      }
    });
  }

  void _onStudentChanged(ChildModel? student) {
    if (student == null) return;
    setState(() {
      _selectedStudent = student;
    });
  }

  // Pick Date
  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  // -------------------------------------------------------------
  // DETERMINISTIC AI WRITING ASSISTANT
  // -------------------------------------------------------------
  void _generateDeterministicAiSuggestions() {
    final notes = _notesController.text.trim().toLowerCase();
    final studentName = _selectedStudent.name.split(' ').first;
    final primaryCategory =
        _selectedCategories.isNotEmpty ? _selectedCategories.first : 'Learning';

    if (notes.contains('drawing') ||
        notes.contains('draw') ||
        notes.contains('paint') ||
        notes.contains('art') ||
        primaryCategory == 'Creative Expression') {
      _aiSuggestedPhrase =
          '$studentName showed enthusiasm during drawing activities and explored different colors and shapes with focused engagement.';
      _aiSuggestedHomeActivity =
          'Provide large sheets of cardboard and washable non-toxic finger paints for tactile color mixing at home.';
      _aiSuggestedInterests = ['Color mixing', 'Tactile mark-making', 'Visual expression'];
    } else if (notes.contains('talk') ||
        notes.contains('speak') ||
        notes.contains('word') ||
        notes.contains('story') ||
        primaryCategory == 'Communication & Language') {
      _aiSuggestedPhrase =
          '$studentName enthusiastically participated in the group storytelling activity and confidently shared ideas with classmates.';
      _aiSuggestedHomeActivity =
          'Read rhyming bedtime stories together and pause to let $studentName predict what happens next.';
      _aiSuggestedInterests = ['Storytelling', 'Verbal turn-taking', 'Character questions'];
    } else if (notes.contains('run') ||
        notes.contains('jump') ||
        notes.contains('walk') ||
        notes.contains('balance') ||
        primaryCategory == 'Gross Motor Activities') {
      _aiSuggestedPhrase =
          '$studentName navigated the outdoor obstacle course with agility, demonstrating steady balance and physical self-awareness.';
      _aiSuggestedHomeActivity =
          'Practice walking along garden chalk lines and gentle hopscotch in the park to build bilateral coordination.';
      _aiSuggestedInterests = ['Obstacle paths', 'Balance steps', 'Outdoor playground'];
    } else if (notes.contains('share') ||
        notes.contains('friend') ||
        notes.contains('peer') ||
        primaryCategory == 'Social Interaction') {
      _aiSuggestedPhrase =
          '$studentName demonstrated prosocial cooperative play during group center time, taking turns and supporting classmates.';
      _aiSuggestedHomeActivity =
          'Encourage cooperative games such as passing the ball or baking simple treats to reinforce patient turn-taking.';
      _aiSuggestedInterests = ['Collaborative building', 'Turn-taking', 'Empathetic sharing'];
    } else if (notes.contains('block') ||
        notes.contains('puzzle') ||
        primaryCategory == 'Problem-Solving') {
      _aiSuggestedPhrase =
          '$studentName approached multi-step spatial challenges with persistence, testing different puzzle configurations patiently.';
      _aiSuggestedHomeActivity =
          'Offer simple 6-to-12 piece wooden jigsaw puzzles and shape sorters for quiet afternoon play.';
      _aiSuggestedInterests = ['Shape sorting', 'Pattern alignment', 'Spatial geometry'];
    } else {
      _aiSuggestedPhrase =
          '$studentName engaged actively in $primaryCategory, showing curiosity, sustained focus, and purposeful milestone exploration.';
      _aiSuggestedHomeActivity =
          'Talk about today\'s nursery discoveries during dinnertime and celebrate little everyday achievements.';
      _aiSuggestedInterests = ['$primaryCategory exploration', 'Focused task curiosity', 'Milestone confidence'];
    }

    setState(() {
      _showAiCard = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.white, size: 16),
            SizedBox(width: 8),
            Expanded(
              child: Text('SmartNest AI Assistant: Deterministic suggestions updated.'),
            ),
          ],
        ),
        backgroundColor: AppColors.lavenderDark,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _applyAiPhrase() {
    setState(() {
      _notesController.text = _aiSuggestedPhrase;
      if (_titleController.text.trim().isEmpty) {
        _titleController.text =
            '${_selectedCategories.isNotEmpty ? _selectedCategories.first : "Learning"} Milestone';
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Constructive phrasing applied to teacher notes.'),
        backgroundColor: AppColors.mintGreenDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _applyAiHomeActivity() {
    setState(() {
      _recommendationController.text = _aiSuggestedHomeActivity;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Home-learning activity added to recommendations.'),
        backgroundColor: AppColors.mintGreenDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // -------------------------------------------------------------
  // PHOTO ATTACHMENT PICKER MODAL
  // -------------------------------------------------------------
  void _openPhotoAttachmentPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration:  BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.palette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Attach Child Artwork or Classroom Photo',
                style: TeacherTextStyles.sectionHeading(fontSize: 18),
              ),
              const SizedBox(height: 6),
              Text(
                'Select authorized classroom documentation images or artwork samples for local demo preview.',
                style: TeacherTextStyles.caption(fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              ...ObservationPhotoAttachment.presetPhotos.map((photo) {
                final isAttached = _attachedPhotos.any((p) => p.id == photo.id);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isAttached ? context.palette.skyTint.withValues(alpha: 0.5) : context.palette.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isAttached ? AppColors.skyBlueDark : context.palette.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: context.palette.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.palette.border),
                        ),
                        child: Center(
                          child: Text(photo.emoji, style: const TextStyle(fontSize: 22)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  photo.title,
                                  style: TeacherTextStyles.cardTitle(fontSize: 14),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: photo.accentColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    photo.category,
                                    style: TeacherTextStyles.caption(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: photo.accentColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              photo.description,
                              style: TeacherTextStyles.caption(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isAttached ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                          color: isAttached ? AppColors.mintGreenDark : AppColors.skyBlueDark,
                        ),
                        onPressed: () {
                          setState(() {
                            if (isAttached) {
                              _attachedPhotos.removeWhere((p) => p.id == photo.id);
                            } else {
                              _attachedPhotos.add(photo);
                            }
                          });
                          Navigator.pop(ctx);
                        },
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'Note: Photos are stored locally for classroom preview. Cloud upload is disabled.',
                  textAlign: TextAlign.center,
                  style: TeacherTextStyles.caption(fontSize: 11, color: context.palette.textMuted),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // -------------------------------------------------------------
  // SAVE / UPDATE OBSERVATION
  // -------------------------------------------------------------
  void _saveObservation({bool isDraft = false}) {
    final title = _titleController.text.trim();
    final notes = _notesController.text.trim();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter an observation title.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter teacher observation notes.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final primaryCategory =
        _selectedCategories.isNotEmpty ? _selectedCategories.first : 'Learning';

    final observation = ChildObservationModel(
      id: _isEditing && _editingObservationId != null
          ? _editingObservationId!
          : 'obs_${DateTime.now().millisecondsSinceEpoch}',
      studentId: _selectedStudent.id,
      studentName: _selectedStudent.name,
      studentAvatar: _selectedStudent.avatarEmoji,
      date: _selectedDate,
      domain: primaryCategory,
      title: title,
      description: _descriptionController.text.trim().isNotEmpty
          ? _descriptionController.text.trim()
          : notes,
      observationNotes: notes,
      aiSuggestedSummary: _aiSuggestedPhrase.isNotEmpty
          ? _aiSuggestedPhrase
          : 'Demonstrated purposeful progress in $primaryCategory.',
      isParentVisible: isDraft ? false : _isParentVisible,
      indicator: _selectedIndicator,
      categories: _selectedCategories.toList(),
      tags: [primaryCategory, ..._aiSuggestedInterests],
      learningMilestone: '${_selectedIndicator.label} in $primaryCategory',
      teacherRecommendation: _recommendationController.text.trim().isNotEmpty
          ? _recommendationController.text.trim()
          : 'Continue positive reinforcement and playful exploration.',
      associatedActivityId: _selectedAssociatedActivityId,
      associatedActivityTitle: _selectedAssociatedActivityTitle,
      photos: List.from(_attachedPhotos),
      homeActivitySuggestions: _aiSuggestedHomeActivity.isNotEmpty
          ? [_aiSuggestedHomeActivity]
          : const [],
      observedInterests: List.from(_aiSuggestedInterests),
      isDraft: isDraft,
    );

    repo.saveObservation(observation);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isDraft
              ? 'Draft saved for ${_selectedStudent.name}.'
              : _isEditing
                  ? 'Observation updated for ${_selectedStudent.name}.'
                  : 'Observation recorded for ${_selectedStudent.name}.',
        ),
        backgroundColor: AppColors.mintGreenDark,
        behavior: SnackBarBehavior.floating,
      ),
    );

    _clearForm();
    // Switch to history tab to see saved result
    _tabController.animateTo(1);
  }

  void _clearForm() {
    setState(() {
      _isEditing = false;
      _editingObservationId = null;
      _titleController.clear();
      _descriptionController.clear();
      _notesController.clear();
      _recommendationController.clear();
      _selectedCategories = {'Communication & Language'};
      _selectedIndicator = LearningObservationIndicator.showingConfidence;
      _selectedAssociatedActivityId = null;
      _selectedAssociatedActivityTitle = null;
      _isParentVisible = false;
      _attachedPhotos.clear();
      _showAiCard = false;
      _aiSuggestedPhrase = '';
      _aiSuggestedHomeActivity = '';
      _aiSuggestedInterests = [];
    });
  }

  void _loadObservationForEditing(ChildObservationModel obs) {
    setState(() {
      _isEditing = true;
      _editingObservationId = obs.id;
      _selectedDate = obs.date;
      _titleController.text = obs.title;
      _descriptionController.text = obs.description;
      _notesController.text = obs.observationNotes;
      _recommendationController.text = obs.teacherRecommendation;
      _selectedCategories = Set.from(obs.effectiveCategories);
      _selectedIndicator = obs.indicator;
      _selectedAssociatedActivityId = obs.associatedActivityId;
      _selectedAssociatedActivityTitle = obs.associatedActivityTitle;
      _isParentVisible = obs.isParentVisible;
      _attachedPhotos.clear();
      _attachedPhotos.addAll(obs.photos);
      _showAiCard = false;

      // Select student if different
      final studentMatch = repo.allStudents.where((s) => s.id == obs.studentId);
      if (studentMatch.isNotEmpty) {
        _selectedStudent = studentMatch.first;
      }
    });

    _tabController.animateTo(0);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Editing observation: "${obs.title}".'),
        backgroundColor: AppColors.skyBlueDark,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // -------------------------------------------------------------
  // VIEW OBSERVATION DETAILS MODAL
  // -------------------------------------------------------------
  void _showObservationDetailsSheet(ChildObservationModel obs) {
    final dateStr = DateFormat('EEEE, MMM d, y • h:mm a').format(obs.date);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration:  BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.palette.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Student Profile Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: context.palette.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: context.palette.border),
                            ),
                            child: Center(
                              child: Text(obs.studentAvatar, style: const TextStyle(fontSize: 24)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  obs.studentName,
                                  style: TeacherTextStyles.sectionHeading(fontSize: 17),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  dateStr,
                                  style: TeacherTextStyles.caption(fontSize: 11.5),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: obs.isParentVisible ? context.palette.mintTint : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: obs.isParentVisible ? AppColors.secondaryMintGreen : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            obs.isParentVisible ? Icons.visibility_rounded : Icons.lock_outline_rounded,
                            size: 13,
                            color: obs.isParentVisible ? AppColors.mintGreenDark : context.palette.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            obs.isParentVisible ? 'Parent-Visible' : 'Private Teacher Note',
                            style: TeacherTextStyles.caption(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: obs.isParentVisible ? AppColors.mintGreenDark : context.palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                 Divider(height: 1, color: context.palette.border),
                const SizedBox(height: 16),

                // Title
                Text(obs.title, style: TeacherTextStyles.sectionHeading(fontSize: 18)),
                const SizedBox(height: 8),

                // Indicator & Categories Row
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: obs.indicator.backgroundColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: obs.indicator.color.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(obs.indicator.emoji, style: const TextStyle(fontSize: 13)),
                          const SizedBox(width: 4),
                          Text(
                            obs.indicator.label,
                            style: TeacherTextStyles.caption(
                              fontWeight: FontWeight.w700,
                              color: obs.indicator.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...obs.effectiveCategories.map((c) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: context.palette.lavenderTint,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.lavenderDark.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          c,
                          style: TeacherTextStyles.caption(
                            color: AppColors.lavenderDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }),
                  ],
                ),

                if (obs.associatedActivityTitle != null && obs.associatedActivityTitle!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.palette.skyTint.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.skyBlueDark.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.link_rounded, size: 16, color: AppColors.skyBlueDark),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Linked Activity: ${obs.associatedActivityTitle}',
                            style: TeacherTextStyles.caption(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.skyBlueDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Observation Notes
                Text('Teacher Notes'.tr(), style: TeacherTextStyles.formLabel()),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.palette.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: Text(
                    obs.observationNotes,
                    style: TeacherTextStyles.bodyText(fontSize: 13.5, height: 1.45),
                  ),
                ),

                if (obs.photos.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Photo & Artwork Attachments'.tr(), style: TeacherTextStyles.formLabel()),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: obs.photos.map((photo) {
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: context.palette.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.palette.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(photo.emoji, style: const TextStyle(fontSize: 20)),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(photo.title, style: TeacherTextStyles.cardTitle(fontSize: 13)),
                                Text(photo.category, style: TeacherTextStyles.caption(fontSize: 10.5)),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],

                if (obs.teacherRecommendation.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Home-Learning & Teacher Recommendations', style: TeacherTextStyles.formLabel()),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBF8FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.lavender.withValues(alpha: 0.6)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.family_restroom_rounded, size: 16, color: AppColors.lavenderDark),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            obs.teacherRecommendation,
                            style: TeacherTextStyles.bodyText(fontSize: 13, color: AppColors.lavenderDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Modal Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _loadObservationForEditing(obs);
                        },
                        icon: const Icon(Icons.edit_rounded, size: 16),
                        label: Text('Edit Observation'.tr()),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.skyBlueDark,
                          side: const BorderSide(color: AppColors.skyBlueDark),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          repo.toggleObservationVisibility(obs.id);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                !obs.isParentVisible
                                    ? 'Observation marked parent-visible.'
                                    : 'Observation changed to private teacher note.',
                              ),
                              backgroundColor: AppColors.mintGreenDark,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: Icon(
                          obs.isParentVisible ? Icons.lock_outline_rounded : Icons.visibility_rounded,
                          size: 16,
                        ),
                        label: Text(
                          obs.isParentVisible ? 'Make Private' : 'Make Parent-Visible',
                          style: TeacherTextStyles.button(fontSize: 13),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: obs.isParentVisible ? context.palette.textSecondary : AppColors.mintGreenDark,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // -------------------------------------------------------------
  // BUILD METHOD
  // -------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Child Observations',
          style: TeacherTextStyles.cardTitle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        automaticallyImplyLeading: widget.showAppBarBackButton,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: context.palette.border.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x10000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              labelColor: AppColors.skyBlueDark,
              unselectedLabelColor: context.palette.textSecondary,
              labelStyle: TeacherTextStyles.caption(fontWeight: FontWeight.w700, fontSize: 13),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isEditing ? Icons.edit_note_rounded : Icons.edit_rounded,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(_isEditing ? 'Editing Note' : 'Record Observation'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.history_edu_rounded, size: 16),
                      const SizedBox(width: 6),
                      Text('History (${repo.observations.length})'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Form
          _buildRecordObservationTab(),
          // Tab 2: History
          _buildObservationHistoryTab(),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 1: RECORD OBSERVATION FORM
  // -------------------------------------------------------------
  Widget _buildRecordObservationTab() {
    final assignedClasses = repo.assignedClassrooms;
    final currentStudents = _getStudentsForClassroom(_selectedClassroom);
    final formattedDate = DateFormat('EEE, MMM d, y').format(_selectedDate);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Screen Header Banner
            _buildScreenHeaderBanner(),

            const SizedBox(height: 14),

            // Editing Banner
            if (_isEditing) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: context.palette.skyTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.skyBlueDark),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.edit_rounded, size: 16, color: AppColors.skyBlueDark),
                        const SizedBox(width: 8),
                        Text(
                          'Editing observation for ${_selectedStudent.name}',
                          style: TeacherTextStyles.caption(
                            fontWeight: FontWeight.w700,
                            color: AppColors.skyBlueDark,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: _clearForm,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Cancel Edit',
                        style: TeacherTextStyles.caption(
                          fontWeight: FontWeight.w700,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Student Selection Card
            _buildStudentSelectionCard(assignedClasses, currentStudents),

            const SizedBox(height: 16),

            // Date Picker Card
            _buildDatePickerCard(formattedDate),

            const SizedBox(height: 16),

            // Observation Title
            Text('Observation Title *'.tr(), style: TeacherTextStyles.formLabel()),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: 'e.g., Creative Expression & Leaf Painting',
                prefixIcon: const Icon(Icons.title_rounded, color: AppColors.skyBlueDark, size: 20),
                filled: true,
                fillColor: context.palette.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:  BorderSide(color: context.palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:  BorderSide(color: context.palette.border),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Observation Categories (9 Required Categories)
            _buildCategoriesSection(),

            const SizedBox(height: 16),

            // Qualitative Learning Indicators (Exploring, Practicing, Showing Confidence, Not Observed)
            _buildQualitativeIndicatorsSection(),

            const SizedBox(height: 16),

            // Short Description
            Text('Short Description / Summary', style: TeacherTextStyles.formLabel()),
            const SizedBox(height: 6),
            TextField(
              controller: _descriptionController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Brief summary of milestone or learning engagement...',
                filled: true,
                fillColor: context.palette.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:  BorderSide(color: context.palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:  BorderSide(color: context.palette.border),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Teacher Notes (Strengths-based)
            _buildTeacherNotesSection(),

            const SizedBox(height: 16),

            // SmartNest AI Writing Assistant (Deterministic Simulation)
            _buildSmartNestAiAssistantSection(),

            const SizedBox(height: 16),

            // Associated Classroom Activity (Optional Link)
            _buildAssociatedActivitySection(),

            const SizedBox(height: 16),

            // Photo Attachments Section (Artwork, Projects, Authorized)
            _buildPhotoAttachmentsSection(),

            const SizedBox(height: 16),

            // Privacy & Visibility Controls
            _buildPrivacyVisibilitySection(),

            const SizedBox(height: 24),

            // Form Submit Actions
            _buildFormActions(),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // 1. Screen Header Banner
  Widget _buildScreenHeaderBanner() {
    final formattedDate = DateFormat('MMMM d, y').format(_selectedDate);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: context.palette.yellowTint,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.yellowDark.withValues(alpha: 0.3)),
            ),
            child: Center(
              child: Text(
                _selectedStudent.avatarEmoji,
                style: const TextStyle(fontSize: 28),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Child Observations'.tr(),
                      style: TeacherTextStyles.sectionHeading(fontSize: 17),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: context.palette.skyTint,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        formattedDate,
                        style: TeacherTextStyles.caption(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.skyBlueDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Celebrate every little milestone!',
                  style: TeacherTextStyles.caption(
                    fontSize: 12.5,
                    color: AppColors.peachDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                     Icon(Icons.auto_stories_rounded, size: 13, color: context.palette.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      '${_selectedStudent.name} • ${_selectedStudent.className}',
                      style: TeacherTextStyles.caption(fontSize: 11.5, color: context.palette.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 2. Student Selection Card
  Widget _buildStudentSelectionCard(
    List<ClassroomModel> assignedClasses,
    List<ChildModel> currentStudents,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Child & Classroom', style: TeacherTextStyles.formLabel(fontSize: 13)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  color: context.palette.background,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: context.palette.border),
                ),
                child: Text(
                  '${currentStudents.length} Students in Class',
                  style: TeacherTextStyles.caption(fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Classroom Selector
          Row(
            children: [
              const Icon(Icons.meeting_room_outlined, size: 18, color: AppColors.skyBlueDark),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: context.palette.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<ClassroomModel>(
                      value: assignedClasses.any((c) => c.id == _selectedClassroom.id)
                          ? _selectedClassroom
                          : assignedClasses.first,
                      isExpanded: true,
                      items: assignedClasses.map((c) {
                        return DropdownMenuItem<ClassroomModel>(
                          value: c,
                          child: Text(
                            '${c.name} (${c.ageGroup})',
                            style: TeacherTextStyles.bodyText(fontSize: 13.5),
                          ),
                        );
                      }).toList(),
                      onChanged: _onClassroomChanged,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Searchable Student Selector
          Row(
            children: [
              const Icon(Icons.face_rounded, size: 18, color: AppColors.skyBlueDark),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: context.palette.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<ChildModel>(
                      value: currentStudents.any((s) => s.id == _selectedStudent.id)
                          ? _selectedStudent
                          : (currentStudents.isNotEmpty ? currentStudents.first : null),
                      isExpanded: true,
                      items: currentStudents.map((s) {
                        return DropdownMenuItem<ChildModel>(
                          value: s,
                          child: Row(
                            children: [
                              Text(s.avatarEmoji, style: const TextStyle(fontSize: 18)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${s.name} (Age ${s.age})',
                                  style: TeacherTextStyles.bodyText(fontSize: 13.5),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: _onStudentChanged,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Selected Child Profile Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.palette.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: Center(
                    child: Text(_selectedStudent.avatarEmoji, style: const TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedStudent.name,
                        style: TeacherTextStyles.cardTitle(fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Class: ${_selectedStudent.className}  •  Age: ${_selectedStudent.age} years',
                        style: TeacherTextStyles.caption(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.palette.mintTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${repo.getObservationsForStudent(_selectedStudent.id).length} Records',
                    style: TeacherTextStyles.caption(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mintGreenDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 3. Date Picker Card
  Widget _buildDatePickerCard(String formattedDate) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.skyBlueDark),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Observation Date', style: TeacherTextStyles.caption(fontSize: 11)),
                  Text(formattedDate, style: TeacherTextStyles.cardTitle(fontSize: 13.5)),
                ],
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: _selectDate,
            icon: const Icon(Icons.edit_calendar_rounded, size: 14),
            label: const Text('Change Date'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.skyBlueDark,
              side: const BorderSide(color: AppColors.skyBlueDark),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
          ),
        ],
      ),
    );
  }

  // 4. Observation Categories (9 Categories)
  Widget _buildCategoriesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Observation Categories *'.tr(), style: TeacherTextStyles.formLabel()),
            Text(
              '${_selectedCategories.length} Selected',
              style: TeacherTextStyles.caption(fontSize: 11, color: AppColors.skyBlueDark),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Select single or multiple categories representing the child\'s learning experience.',
          style: TeacherTextStyles.caption(fontSize: 11.5),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: allCategories.map((category) {
            final isSelected = _selectedCategories.contains(category);
            return FilterChip(
              selected: isSelected,
              label: Text(category),
              avatar: Icon(
                _getCategoryIcon(category),
                size: 14,
                color: isSelected ? AppColors.skyBlueDark : context.palette.textSecondary,
              ),
              onSelected: (val) {
                setState(() {
                  if (val) {
                    _selectedCategories.add(category);
                  } else {
                    if (_selectedCategories.length > 1) {
                      _selectedCategories.remove(category);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('At least one observation category must remain selected.'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    }
                  }
                });
              },
              backgroundColor: context.palette.card,
              selectedColor: context.palette.skyTint,
              checkmarkColor: AppColors.skyBlueDark,
              labelStyle: TeacherTextStyles.caption(
                fontSize: 12,
                color: isSelected ? AppColors.skyBlueDark : context.palette.textPrimary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
              side: BorderSide(
                color: isSelected ? AppColors.skyBlueDark : context.palette.border,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            );
          }).toList(),
        ),
      ],
    );
  }

  // 5. Qualitative Learning Observation Indicators
  Widget _buildQualitativeIndicatorsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Learning Observation Indicator *', style: TeacherTextStyles.formLabel(fontSize: 13)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: context.palette.background,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: context.palette.border),
                ),
                child: Text(
                  'Qualitative Choice',
                  style: TeacherTextStyles.caption(fontSize: 10.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Reflects the child\'s classroom participation style and comfort with this milestone.',
            style: TeacherTextStyles.caption(fontSize: 11.5),
          ),
          const SizedBox(height: 12),

          // 4 Qualitative Choices
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: LearningObservationIndicator.values.map((indicator) {
              final isSelected = _selectedIndicator == indicator;
              return InkWell(
                onTap: () => setState(() => _selectedIndicator = indicator),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? indicator.backgroundColor : context.palette.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? indicator.color : context.palette.border,
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(indicator.emoji, style: const TextStyle(fontSize: 15)),
                      const SizedBox(width: 6),
                      Text(
                        indicator.label,
                        style: TeacherTextStyles.caption(
                          fontSize: 12.5,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? indicator.color : context.palette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 10),

          // Description of current selection
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _selectedIndicator.backgroundColor.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _selectedIndicator.color.withValues(alpha: 0.2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_selectedIndicator.icon, size: 15, color: _selectedIndicator.color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _selectedIndicator.description,
                    style: TeacherTextStyles.caption(
                      fontSize: 11.5,
                      color: _selectedIndicator.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Non-medical Disclaimer
          Text(
            'Note: Qualitative indicators document classroom participation and experiences. They do not constitute medical assessments or standardized percentages.',
            style: TeacherTextStyles.caption(fontSize: 10.5, color: context.palette.textMuted),
          ),
        ],
      ),
    );
  }

  // 6. Teacher Notes Section
  Widget _buildTeacherNotesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Teacher Observation Notes *', style: TeacherTextStyles.formLabel()),
            Text(
              'Strengths-based',
              style: TeacherTextStyles.caption(fontSize: 11, color: AppColors.mintGreenDark, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: context.palette.mintTint.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.mintGreenDark.withValues(alpha: 0.2)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lightbulb_outline_rounded, size: 15, color: AppColors.mintGreenDark),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Record factual observations and positive behaviors (e.g., "Amaya enthusiastically participated in the group storytelling activity and confidently shared her ideas with classmates."). Avoid unsupported labels.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.mintGreenDark,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _notesController,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Describe specific actions, child quotes, peer interactions, or milestone moments...',
            filled: true,
            fillColor: context.palette.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:  BorderSide(color: context.palette.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:  BorderSide(color: context.palette.border),
            ),
          ),
        ),
      ],
    );
  }

  // 7. SmartNest AI Writing Assistant (Deterministic)
  Widget _buildSmartNestAiAssistantSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF7FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lavender.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, size: 18, color: AppColors.lavenderDark),
                  const SizedBox(width: 8),
                  Text(
                    'SmartNest AI Writing Assistant',
                    style: TeacherTextStyles.cardTitle(
                      fontSize: 14.5,
                      color: AppColors.lavenderDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: context.palette.lavenderTint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Simulation',
                  style: TeacherTextStyles.caption(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.lavenderDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Generate constructive phrasing improvements, related home-learning ideas, and observed classroom interests. Teachers review and edit all suggestions.',
            style: TeacherTextStyles.caption(fontSize: 11.5, color: context.palette.textSecondary),
          ),
          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: _generateDeterministicAiSuggestions,
            icon: const Icon(Icons.auto_awesome_rounded, size: 15),
            label: Text(
              _showAiCard ? 'Refresh AI Suggestions' : 'Suggest Constructive Phrasing & Home Ideas',
              style: TeacherTextStyles.caption(fontWeight: FontWeight.w700, color: AppColors.lavenderDark),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.lavenderDark,
              side: const BorderSide(color: AppColors.lavenderDark),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),

          if (_showAiCard) ...[
            const SizedBox(height: 14),

            // 1. Phrasing Suggestion
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.lavender.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '✨ Constructive Phrasing Suggestion',
                          style: TeacherTextStyles.caption(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.lavenderDark,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _applyAiPhrase,
                        icon: const Icon(Icons.check_rounded, size: 13),
                        label: Text('Apply to Notes'.tr()),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.mintGreenDark,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _aiSuggestedPhrase,
                    style: TeacherTextStyles.bodyText(fontSize: 13, height: 1.35),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // 2. Home-Learning Activities
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.lavender.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '🏡 Related Home-Learning Activity',
                          style: TeacherTextStyles.caption(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.peachDark,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _applyAiHomeActivity,
                        icon: const Icon(Icons.add_rounded, size: 13),
                        label: const Text('Add to Recommendation'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.peachDark,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _aiSuggestedHomeActivity,
                    style: TeacherTextStyles.bodyText(fontSize: 13, height: 1.35),
                  ),
                ],
              ),
            ),

            if (_aiSuggestedInterests.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.lavender.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🎯 Observed Classroom Interests',
                      style: TeacherTextStyles.caption(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.skyBlueDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _aiSuggestedInterests.map((interest) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: context.palette.skyTint,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            interest,
                            style: TeacherTextStyles.caption(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.skyBlueDark,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 10),
            // Editable recommendation field
            Text('Teacher Recommendations for Home Learning', style: TeacherTextStyles.formLabel(fontSize: 12.5)),
            const SizedBox(height: 4),
            TextField(
              controller: _recommendationController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Home learning ideas or teacher next-step suggestions...',
                filled: true,
                fillColor: context.palette.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:  BorderSide(color: context.palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:  BorderSide(color: context.palette.border),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 8. Associated Classroom Activity (Optional)
  Widget _buildAssociatedActivitySection() {
    final activities = repo.getActivitiesForClassroom(_selectedClassroom.id);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Associated Activity (Optional)', style: TeacherTextStyles.formLabel(fontSize: 13)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: context.palette.background,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${activities.length} Available',
                  style: TeacherTextStyles.caption(fontSize: 10.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Link this child observation to a specific classroom activity session.',
            style: TeacherTextStyles.caption(fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: context.palette.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: _selectedAssociatedActivityId,
                isExpanded: true,
                hint: Text('None / Standalone Child Observation'.tr(), style: TeacherTextStyles.bodyText(fontSize: 13)),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text('None / Standalone Child Observation'.tr(), style: TeacherTextStyles.bodyText(fontSize: 13)),
                  ),
                  ...activities.map((act) {
                    return DropdownMenuItem<String?>(
                      value: act.id,
                      child: Text(
                        '${act.title} (${act.category})',
                        style: TeacherTextStyles.bodyText(fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedAssociatedActivityId = val;
                    if (val != null) {
                      final match = activities.firstWhere((a) => a.id == val);
                      _selectedAssociatedActivityTitle = match.title;
                    } else {
                      _selectedAssociatedActivityTitle = null;
                    }
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 9. Photo Attachments Section
  Widget _buildPhotoAttachmentsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Photo & Artwork Attachments'.tr(), style: TeacherTextStyles.formLabel(fontSize: 13)),
              TextButton.icon(
                onPressed: _openPhotoAttachmentPicker,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 15),
                label: Text('Add Photo / Art'.tr()),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.skyBlueDark,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Attach child artwork, classroom projects, or authorized activity documentation (stored locally).',
            style: TeacherTextStyles.caption(fontSize: 11.5),
          ),
          const SizedBox(height: 12),

          if (_attachedPhotos.isEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                color: context.palette.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.palette.border, style: BorderStyle.solid),
              ),
              child: Center(
                child: Column(
                  children: [
                     Icon(Icons.palette_outlined, size: 30, color: context.palette.textMuted),
                    const SizedBox(height: 6),
                    Text(
                      'No artwork or photos attached yet.',
                      style: TeacherTextStyles.caption(fontSize: 12, color: context.palette.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: _openPhotoAttachmentPicker,
                      icon: const Icon(Icons.add_rounded, size: 14),
                      label: const Text('Attach Sample Artwork'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.skyBlueDark,
                        side: const BorderSide(color: AppColors.skyBlueDark),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _attachedPhotos.map((photo) {
                return Container(
                  width: (MediaQuery.of(context).size.width - 64) / 2,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.palette.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: photo.accentColor.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(photo.emoji, style: const TextStyle(fontSize: 22)),
                          IconButton(
                            icon: const Icon(Icons.cancel_rounded, size: 16, color: AppColors.error),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              setState(() {
                                _attachedPhotos.removeWhere((p) => p.id == photo.id);
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        photo.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TeacherTextStyles.cardTitle(fontSize: 12.5),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: photo.accentColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          photo.category,
                          style: TeacherTextStyles.caption(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: photo.accentColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // 10. Privacy & Visibility Controls
  Widget _buildPrivacyVisibilitySection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Privacy & Visibility Status *', style: TeacherTextStyles.formLabel(fontSize: 13)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _isParentVisible ? context.palette.mintTint : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _isParentVisible ? '👁️ Parent-Visible' : '🔒 Private',
                  style: TeacherTextStyles.caption(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _isParentVisible ? AppColors.mintGreenDark : context.palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'New observations default to private. Sensitive or unreviewed notes should never be automatically parent-visible.',
            style: TeacherTextStyles.caption(fontSize: 11.5),
          ),
          const SizedBox(height: 12),

          // Option 1: Private Teacher Note (Default)
          InkWell(
            onTap: () => setState(() => _isParentVisible = false),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: !_isParentVisible ? const Color(0xFFF1F5F9) : context.palette.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: !_isParentVisible ? context.palette.textSecondary : context.palette.border,
                  width: !_isParentVisible ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    !_isParentVisible ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    size: 20,
                    color: !_isParentVisible ? context.palette.textSecondary : context.palette.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Private Teacher Note (Default)',
                          style: TeacherTextStyles.cardTitle(fontSize: 13.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Internal nursery observation for teacher tracking and curriculum planning. Never shared with parents.',
                          style: TeacherTextStyles.caption(fontSize: 11.5, color: context.palette.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Option 2: Parent-Visible Observation
          InkWell(
            onTap: () => setState(() => _isParentVisible = true),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isParentVisible ? context.palette.mintTint.withValues(alpha: 0.5) : context.palette.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isParentVisible ? AppColors.mintGreenDark : context.palette.border,
                  width: _isParentVisible ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isParentVisible ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    size: 20,
                    color: _isParentVisible ? AppColors.mintGreenDark : context.palette.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Parent-Visible Observation',
                          style: TeacherTextStyles.cardTitle(
                            fontSize: 13.5,
                            color: _isParentVisible ? AppColors.mintGreenDark : context.palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Publish to child portfolio and timeline visible on the Parent Child Summary.',
                          style: TeacherTextStyles.caption(fontSize: 11.5, color: context.palette.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 11. Form Action Buttons
  Widget _buildFormActions() {
    return Row(
      children: [
        // Save Draft Button
        Expanded(
          flex: 4,
          child: OutlinedButton.icon(
            onPressed: () => _saveObservation(isDraft: true),
            icon: const Icon(Icons.bookmark_border_rounded, size: 16),
            label: Text('Save Draft'.tr(), style: TeacherTextStyles.button(color: context.palette.textSecondary, fontSize: 13.5)),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.palette.textSecondary,
              side:  BorderSide(color: context.palette.border),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Primary Save Button
        Expanded(
          flex: 6,
          child: ElevatedButton.icon(
            onPressed: () => _saveObservation(isDraft: false),
            icon: Icon(_isEditing ? Icons.save_rounded : Icons.check_circle_outline_rounded, size: 18),
            label: Text(
              _isEditing ? 'Update Observation' : 'Save Observation',
              style: TeacherTextStyles.button(fontSize: 14),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.skyBlueDark,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 2: OBSERVATION HISTORY
  // -------------------------------------------------------------
  Widget _buildObservationHistoryTab() {
    var list = repo.observations;

    // Filter by selected child if toggled
    if (_historySelectedChildOnly) {
      list = list.where((o) => o.studentId == _selectedStudent.id).toList();
    }

    // Filter by category
    if (_historyCategoryFilter != 'All') {
      list = list.where((o) => o.effectiveCategories.contains(_historyCategoryFilter) || o.domain == _historyCategoryFilter).toList();
    }

    // Filter by date
    if (_historyDateFilter != 'All') {
      final now = DateTime.now();
      if (_historyDateFilter == 'Today') {
        list = list.where((o) =>
            o.date.year == now.year &&
            o.date.month == now.month &&
            o.date.day == now.day).toList();
      } else if (_historyDateFilter == 'Past 7 Days') {
        final sevenDaysAgo = now.subtract(const Duration(days: 7));
        list = list.where((o) => o.date.isAfter(sevenDaysAgo)).toList();
      } else if (_historyDateFilter == 'This Month') {
        list = list.where((o) =>
            o.date.year == now.year &&
            o.date.month == now.month).toList();
      }
    }

    // Filter by search query
    final query = _searchHistoryController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((o) {
        return o.title.toLowerCase().contains(query) ||
            o.observationNotes.toLowerCase().contains(query) ||
            o.studentName.toLowerCase().contains(query) ||
            o.domain.toLowerCase().contains(query);
      }).toList();
    }

    return SafeArea(
      child: Column(
        children: [
          // Header Filter Controls
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            color: context.palette.card,
            child: Column(
              children: [
                // Search Input
                TextField(
                  controller: _searchHistoryController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search observations by title, notes, or student...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.skyBlueDark),
                    suffixIcon: _searchHistoryController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchHistoryController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: context.palette.background,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:  BorderSide(color: context.palette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:  BorderSide(color: context.palette.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Child Scope & Category Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () {
                        setState(() {
                          _historySelectedChildOnly = !_historySelectedChildOnly;
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _historySelectedChildOnly ? context.palette.skyTint : context.palette.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _historySelectedChildOnly ? AppColors.skyBlueDark : context.palette.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _historySelectedChildOnly ? Icons.person_rounded : Icons.groups_rounded,
                              size: 15,
                              color: _historySelectedChildOnly ? AppColors.skyBlueDark : context.palette.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _historySelectedChildOnly
                                  ? '${_selectedStudent.name.split(" ").first} Only'
                                  : 'All Classroom',
                              style: TeacherTextStyles.caption(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _historySelectedChildOnly ? AppColors.skyBlueDark : context.palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Filters: Category & Date
                    Row(
                      children: [
                        // Category Dropdown
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: context.palette.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: context.palette.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _historyCategoryFilter,
                              items: ['All', ...allCategories].map((cat) {
                                return DropdownMenuItem<String>(
                                  value: cat,
                                  child: Text(
                                    cat.length > 14 ? '${cat.substring(0, 13)}...' : cat,
                                    style: TeacherTextStyles.caption(fontSize: 11.5),
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _historyCategoryFilter = val);
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Date Dropdown
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: context.palette.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: context.palette.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _historyDateFilter,
                              items: ['All', 'Today', 'Past 7 Days', 'This Month'].map((d) {
                                return DropdownMenuItem<String>(
                                  value: d,
                                  child: Text(d, style: TeacherTextStyles.caption(fontSize: 11.5)),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _historyDateFilter = val);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

           Divider(height: 1, color: context.palette.border),

          // Observation Cards List
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                           Icon(Icons.history_toggle_off_rounded, size: 48, color: context.palette.textMuted),
                          const SizedBox(height: 12),
                          Text('No observations found', style: TeacherTextStyles.sectionHeading(fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(
                            _historySelectedChildOnly
                                ? 'No records found for ${_selectedStudent.name}. Tap "Record Observation" to add one!'
                                : 'Try clearing your search query or category filters.',
                            textAlign: TextAlign.center,
                            style: TeacherTextStyles.caption(fontSize: 12.5),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: () => _tabController.animateTo(0),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: Text('New Observation'.tr()),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.skyBlueDark,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    itemBuilder: (ctx, index) {
                      final obs = list[index];
                      return _buildObservationHistoryCard(obs);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // History Observation Card
  Widget _buildObservationHistoryCard(ChildObservationModel obs) {
    final dateStr = DateFormat('MMM d, y • h:mm a').format(obs.date);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Avatar, Student Name, Date, Visibility Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: context.palette.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(obs.studentAvatar, style: const TextStyle(fontSize: 22)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(obs.studentName, style: TeacherTextStyles.cardTitle(fontSize: 14.5)),
                      Text(dateStr, style: TeacherTextStyles.caption(fontSize: 11)),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: obs.isParentVisible ? context.palette.mintTint : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: obs.isParentVisible ? AppColors.secondaryMintGreen : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Text(
                  obs.isParentVisible ? '👁️ Parent-Visible' : '🔒 Private Note',
                  style: TeacherTextStyles.caption(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: obs.isParentVisible ? AppColors.mintGreenDark : context.palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Title
          Text(
            obs.title,
            style: TeacherTextStyles.cardTitle(fontSize: 15, fontWeight: FontWeight.w700),
          ),

          const SizedBox(height: 6),

          // Indicator & Category Tags
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: obs.indicator.backgroundColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(obs.indicator.emoji, style: const TextStyle(fontSize: 11)),
                    const SizedBox(width: 4),
                    Text(
                      obs.indicator.label,
                      style: TeacherTextStyles.caption(
                        color: obs.indicator.color,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: context.palette.lavenderTint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  obs.domain,
                  style: TeacherTextStyles.caption(
                    color: AppColors.lavenderDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
              if (obs.photos.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: context.palette.skyTint,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.photo_library_outlined, size: 11, color: AppColors.skyBlueDark),
                      const SizedBox(width: 3),
                      Text(
                        '${obs.photos.length} Photos',
                        style: TeacherTextStyles.caption(
                          color: AppColors.skyBlueDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 8),

          // Short Notes Snippet
          Text(
            obs.observationNotes,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TeacherTextStyles.bodyText(fontSize: 13, height: 1.4),
          ),

          const SizedBox(height: 12),

          // Bottom Actions Row: View Details & Edit
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () => _showObservationDetailsSheet(obs),
                icon: const Icon(Icons.visibility_outlined, size: 15),
                label: Text('View Full Details'.tr()),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.skyBlueDark,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      obs.isParentVisible ? Icons.lock_outline_rounded : Icons.visibility_rounded,
                      size: 18,
                      color: obs.isParentVisible ? context.palette.textSecondary : AppColors.mintGreenDark,
                    ),
                    tooltip: obs.isParentVisible ? 'Make Private' : 'Make Parent-Visible',
                    onPressed: () {
                      repo.toggleObservationVisibility(obs.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            !obs.isParentVisible
                                ? 'Observation marked parent-visible.'
                                : 'Observation made private.',
                          ),
                          backgroundColor: AppColors.mintGreenDark,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.skyBlueDark),
                    tooltip: 'Edit Observation'.tr(),
                    onPressed: () => _loadObservationForEditing(obs),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                    tooltip: 'Delete Observation'.tr(),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          title: Text('Delete Observation?'.tr()),
                          content: Text('Are you sure you want to delete observation "${obs.title}"?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dCtx),
                              child: Text('Cancel'.tr()),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                repo.deleteObservation(obs.id);
                                Navigator.pop(dCtx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Observation deleted.'),
                                    backgroundColor: AppColors.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                              child: Text('Delete'.tr(), style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String cat) {
    switch (cat) {
      case 'Communication & Language':
        return Icons.chat_bubble_outline_rounded;
      case 'Creative Expression':
        return Icons.palette_outlined;
      case 'Social Interaction':
        return Icons.people_outline_rounded;
      case 'Emotional Expression':
        return Icons.sentiment_satisfied_alt_rounded;
      case 'Fine Motor Activities':
        return Icons.pan_tool_outlined;
      case 'Gross Motor Activities':
        return Icons.directions_run_rounded;
      case 'Early Mathematics':
        return Icons.calculate_outlined;
      case 'Problem-Solving':
        return Icons.psychology_outlined;
      case 'Independence':
        return Icons.star_outline_rounded;
      default:
        return Icons.school_outlined;
    }
  }
}
