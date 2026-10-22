import 'package:flutter/material.dart';

enum ScheduleStatus { completed, inProgress, upcoming }

class ClassroomScheduleModel {
  final String id;
  final String title;
  final String timeRange;
  final String category;
  final ScheduleStatus status;
  final String location;
  final String description;
  final IconData icon;
  final String illustrationEmoji;
  final Color categoryColor;

  const ClassroomScheduleModel({
    required this.id,
    required this.title,
    required this.timeRange,
    required this.category,
    required this.status,
    required this.location,
    required this.description,
    required this.icon,
    required this.illustrationEmoji,
    required this.categoryColor,
  });

  ClassroomScheduleModel copyWith({
    String? id,
    String? title,
    String? timeRange,
    String? category,
    ScheduleStatus? status,
    String? location,
    String? description,
    IconData? icon,
    String? illustrationEmoji,
    Color? categoryColor,
  }) {
    return ClassroomScheduleModel(
      id: id ?? this.id,
      title: title ?? this.title,
      timeRange: timeRange ?? this.timeRange,
      category: category ?? this.category,
      status: status ?? this.status,
      location: location ?? this.location,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      illustrationEmoji: illustrationEmoji ?? this.illustrationEmoji,
      categoryColor: categoryColor ?? this.categoryColor,
    );
  }

  String get statusLabel {
    switch (status) {
      case ScheduleStatus.completed:
        return 'Completed';
      case ScheduleStatus.inProgress:
        return 'In Progress';
      case ScheduleStatus.upcoming:
        return 'Upcoming';
    }
  }
}
