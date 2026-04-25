import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../data/models/task_model.dart';
import '../../widgets/task_card.dart';

class MyTasksView extends StatefulWidget {
  final Stream<QuerySnapshot> tasksStream;

  const MyTasksView({
    super.key,
    required this.tasksStream,
  });

  @override
  State<MyTasksView> createState() => _MyTasksViewState();
}

class _MyTasksViewState extends State<MyTasksView> {
  // Tabs: 'All Tasks', 'Today', 'Upcoming', 'Completed'
  String _selectedFilter = 'All Tasks';
  bool _isSortAscending = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        _buildFilterBar(),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: widget.tasksStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Color(0xFFFF2D55)));
              }
              if (snapshot.hasError) {
                return const Center(child: Text("Error loading tasks", style: TextStyle(color: Colors.white54)));
              }
              
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return const Center(
                  child: Text("No tasks yet. Create one by clicking + New task", style: TextStyle(color: Colors.white54)),
                );
              }

              // 1. Parsing 
              List<TaskModel> allTasks = docs.map((doc) => TaskModel.fromMap(doc.data() as Map<String, dynamic>)).toList();
              
              // 2. Filtering
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              final tomorrow = today.add(const Duration(days: 1));
              
              List<TaskModel> filteredTasks = allTasks.where((task) {
                if (_selectedFilter == 'Completed') return task.isCompleted;
                if (_selectedFilter == 'All Tasks') return true;
                
                if (task.dueDateTime == null) return false;
                
                final taskDueDay = DateTime(task.dueDateTime!.year, task.dueDateTime!.month, task.dueDateTime!.day);
                if (_selectedFilter == 'Today') {
                  return taskDueDay.isAtSameMomentAs(today);
                } else if (_selectedFilter == 'Upcoming') {
                  return taskDueDay.isAtSameMomentAs(tomorrow) || taskDueDay.isAfter(tomorrow);
                }
                return true;
              }).toList();

              // Empty State after filter
              if (filteredTasks.isEmpty) {
                return const Center(
                  child: Text("No tasks found in this category.", style: TextStyle(color: Colors.white54)),
                );
              }

              // 3. Sorting Feature
              filteredTasks.sort((a, b) {
                // If it's the "Completed" tab, maybe sort by completedAt, 
                // but prompt explicitly asks for "Sort by: Due Date"
                if (a.dueDateTime == null && b.dueDateTime == null) return 0;
                if (a.dueDateTime == null) return _isSortAscending ? 1 : -1;
                if (b.dueDateTime == null) return _isSortAscending ? -1 : 1;
                return _isSortAscending 
                    ? a.dueDateTime!.compareTo(b.dueDateTime!)
                    : b.dueDateTime!.compareTo(a.dueDateTime!);
              });

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                itemCount: filteredTasks.length,
                itemBuilder: (context, index) {
                  return TaskCard(task: filteredTasks[index]);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Tasks',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage and organize all your academic tasks.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Sorting Dropdown Trigger
          GestureDetector(
            onTap: () {
              setState(() {
                _isSortAscending = !_isSortAscending;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF544E58),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sort_rounded, color: Colors.white54, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Sort ${_isSortAscending ? '↑' : '↓'}', 
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    final tabs = ['All Tasks', 'Today', 'Upcoming', 'Completed'];
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: tabs.map((tabLabel) {
            final isSelected = _selectedFilter == tabLabel;
            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedFilter = tabLabel;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFFF2D55).withOpacity(0.2) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? const Color(0xFFFF2D55) : Colors.white10,
                    ),
                  ),
                  child: Text(
                    tabLabel,
                    style: TextStyle(
                      color: isSelected ? const Color(0xFFFF2D55) : Colors.white60,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
