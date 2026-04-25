import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../lib/data/models/task_model.dart';

void main() {
  group('TaskModel Unit Tests', () {
    final DateTime now = DateTime.now();
    
    test('TaskModel correctly converts toMap', () {
      final task = TaskModel(
        id: '123',
        userId: 'user1',
        title: 'Test Task',
        description: 'Test Description',
        createdAt: now,
        dueDateTime: now.add(const Duration(days: 1)),
        priority: TaskPriority.high,
        isCompleted: false,
      );

      final map = task.toMap();

      expect(map['id'], '123');
      expect(map['userId'], 'user1');
      expect(map['title'], 'Test Task');
      expect(map['description'], 'Test Description');
      expect(map['priority'], 'high');
      expect(map['isCompleted'], false);
      expect(map['createdAt'], isA<Timestamp>());
      expect(map['dueDateTime'], isA<Timestamp>());
    });

    test('TaskModel correctly parses fromMap', () {
      final map = {
        'id': '123',
        'userId': 'user1',
        'title': 'Test Task',
        'description': 'Test Description',
        'createdAt': Timestamp.fromDate(now),
        'dueDateTime': Timestamp.fromDate(now.add(const Duration(days: 1))),
        'priority': 'high',
        'isCompleted': true,
        'completedAt': Timestamp.fromDate(now),
      };

      final task = TaskModel.fromMap(map);

      expect(task.id, '123');
      expect(task.userId, 'user1');
      expect(task.title, 'Test Task');
      expect(task.priority, TaskPriority.high);
      expect(task.isCompleted, true);
    });

    test('TaskModel copyWith updates properties correctly', () {
      final task = TaskModel(
        id: '123',
        userId: 'user1',
        title: 'Original Title',
        createdAt: now,
      );

      final updatedTask = task.copyWith(
        title: 'New Title',
        isCompleted: true,
      );

      expect(updatedTask.id, '123'); // Should remain the same
      expect(updatedTask.title, 'New Title'); // Should be updated
      expect(updatedTask.isCompleted, true); // Should be updated
    });
  });
}
