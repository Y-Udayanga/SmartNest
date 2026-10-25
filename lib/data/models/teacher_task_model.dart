import 'package:flutter/material.dart';

enum TaskPriority { high, medium, normal }

class TeacherTaskModel {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String dueTime;
  final bool isCompleted;
  final TaskPriority priority;
  final String actionLabel;
  final String targetRoute;
  final IconData icon;

  const TeacherTaskModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.dueTime,
    this.isCompleted = false,
    this.priority = TaskPriority.normal,
    required this.actionLabel,
    required this.targetRoute,
    required this.icon,
  });

  TeacherTaskModel copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? category,
    String? dueTime,
    bool? isCompleted,
    TaskPriority? priority,
    String? actionLabel,
    String? targetRoute,
    IconData? icon,
  }) {
    return TeacherTaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      category: category ?? this.category,
      dueTime: dueTime ?? this.dueTime,
      isCompleted: isCompleted ?? this.isCompleted,
      priority: priority ?? this.priority,
      actionLabel: actionLabel ?? this.actionLabel,
      targetRoute: targetRoute ?? this.targetRoute,
      icon: icon ?? this.icon,
    );
  }
}
