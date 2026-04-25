import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../models/task_model.dart';

class TaskRepository {
  final FirebaseFirestore _firestore;

  TaskRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _tasksCollection =>
      _firestore.collection('tasks');

  Stream<List<TaskModel>> getTasks(String userId) {
    return _tasksCollection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => TaskModel.fromMap(doc.data()))
          .toList();
    });
  }

  Future<void> addTask(TaskModel task) async {
    await _tasksCollection.doc(task.id).set(task.toMap());
    await _scheduleNotification(task);
  }

  Future<void> updateTask(TaskModel task) async {
    await _tasksCollection.doc(task.id).update(task.toMap());
    await _scheduleNotification(task);
  }

  Future<void> deleteTask(String taskId) async {
    await _tasksCollection.doc(taskId).delete();
    await _cancelAllNotifications(taskId);
  }

  Future<void> _cancelAllNotifications(String taskId) async {
    final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();
    await plugin.cancel(id: "${taskId}_1hr".hashCode);
    await plugin.cancel(id: "${taskId}_30m".hashCode);
    await plugin.cancel(id: "${taskId}_1m".hashCode);
    await plugin.cancel(id: "${taskId}_0m".hashCode);
  }

  Future<void> toggleTaskCompletion(TaskModel task) async {
    final now = DateTime.now();
    await _tasksCollection.doc(task.id).update({
      'isCompleted': !task.isCompleted,
      'completedAt': !task.isCompleted ? Timestamp.fromDate(now) : null,
    });
    
    final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();
    if (!task.isCompleted) {
       // if we are Marking it complete, cancel any pending alarms and update streak
       await _cancelAllNotifications(task.id);
       await _updateUserStreak(task.userId);
    } else {
       // if un-completing, reschedule
       final updatedTask = task.copyWith(isCompleted: false);
       await _scheduleNotification(updatedTask);
    }
  }

  Future<void> _updateUserStreak(String userId) async {
    final statsRef = _firestore.collection('user_stats').doc(userId);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(statsRef);
        
        if (!snapshot.exists) {
          transaction.set(statsRef, {
            'currentStreak': 1,
            'lastActivityDate': Timestamp.fromDate(today),
            'tasksCompleted': 1,
          });
          return;
        }
        
        final data = snapshot.data()!;
        final lastActivityTimestamp = data['lastActivityDate'] as Timestamp?;
        int currentStreak = data['currentStreak'] ?? 0;
        int tasksCompleted = data['tasksCompleted'] ?? 0;
        
        if (lastActivityTimestamp != null) {
          final lastActivity = lastActivityTimestamp.toDate();
          final lastActivityDay = DateTime(lastActivity.year, lastActivity.month, lastActivity.day);
          
          final diff = today.difference(lastActivityDay).inDays;
          
          if (diff == 1) {
            currentStreak += 1;
          } else if (diff > 1) {
            currentStreak = 1;
          }
        } else {
          currentStreak = 1;
        }
        
        transaction.update(statsRef, {
          'currentStreak': currentStreak,
          'lastActivityDate': Timestamp.fromDate(today),
          'tasksCompleted': tasksCompleted + 1,
        });
      });
    } catch (e) {
      // Silently handle streak errors so it doesn't break task completion
    }
  }

  Future<void> _scheduleNotification(TaskModel task) async {
    // Always clear old alarms first to avoid duplicates
    await _cancelAllNotifications(task.id);

    if (task.dueDateTime == null || task.isCompleted) return;

    final now = DateTime.now();
    final intervals = [
      {'id': '${task.id}_1hr', 'duration': const Duration(hours: 1), 'message': 'due in 1 hour'},
      {'id': '${task.id}_30m', 'duration': const Duration(minutes: 30), 'message': 'due in 30 minutes'},
      {'id': '${task.id}_1m', 'duration': const Duration(minutes: 1), 'message': 'due in 1 minute'},
      {'id': '${task.id}_0m', 'duration': Duration.zero, 'message': 'due now'},
    ];

    final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();
    
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'task_reminders',
      'Task Reminders',
      channelDescription: 'Notifications for task deadlines',
      importance: Importance.max,
      priority: Priority.high,
    );
    const NotificationDetails platformDetails = NotificationDetails(android: androidDetails);

    for (var interval in intervals) {
      final scheduledDate = task.dueDateTime!.subtract(interval['duration'] as Duration);
      if (scheduledDate.isAfter(now)) {
        final tz.TZDateTime tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);
        await plugin.zonedSchedule(
          id: (interval['id'] as String).hashCode,
          title: 'Task Reminder: ${task.title}',
          body: 'Your task is ${interval['message']}.',
          scheduledDate: tzScheduledDate,
          notificationDetails: platformDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      }
    }
  }
}
