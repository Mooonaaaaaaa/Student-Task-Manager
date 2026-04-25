import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../data/models/task_model.dart';
import '../../widgets/task_card.dart';

class CalendarView extends StatefulWidget {
  final Stream<QuerySnapshot>? tasksStream;

  const CalendarView({super.key, this.tasksStream});

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  late DateTime _currentMonthDate;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentMonthDate = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _previousMonth() {
    setState(() {
      _currentMonthDate = DateTime(_currentMonthDate.year, _currentMonthDate.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonthDate = DateTime(_currentMonthDate.year, _currentMonthDate.month + 1, 1);
    });
  }

  void _goToToday() {
    setState(() {
      final now = DateTime.now();
      _currentMonthDate = DateTime(now.year, now.month, 1);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        Expanded(
          child: widget.tasksStream == null
              ? _buildContent([])
              : StreamBuilder<QuerySnapshot>(
                  stream: widget.tasksStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: Color(0xFFFF2D55)));
                    }
                    
                    final docs = snapshot.data?.docs ?? [];
                    final tasks = docs.map((doc) => TaskModel.fromMap(doc.data() as Map<String, dynamic>)).toList();
                    
                    return _buildContent(tasks);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildContent(List<TaskModel> allTasks) {
    // Find tasks for the currently selected date
    final selectedDayTasks = allTasks.where((t) {
      if (t.dueDateTime == null) return false;
      return t.dueDateTime!.year == _selectedDate.year &&
             t.dueDateTime!.month == _selectedDate.month &&
             t.dueDateTime!.day == _selectedDate.day;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF2E2430),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: _buildCalendarGrid(allTasks),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Tasks for ${_selectedDate.day} ${_monthName(_selectedDate.month)}',
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: selectedDayTasks.isEmpty
              ? const Center(
                  child: Text(
                    "No tasks scheduled for this day.",
                    style: TextStyle(color: Colors.white54),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  itemCount: selectedDayTasks.length,
                  itemBuilder: (context, index) {
                    return TaskCard(task: selectedDayTasks[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Calendar',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'View your schedule and important dates.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid(List<TaskModel> tasks) {
    final daysInMonth = DateTime(_currentMonthDate.year, _currentMonthDate.month + 1, 0).day;
    final firstWeekday = _currentMonthDate.weekday; // 1 = Monday, 7 = Sunday
    
    // Adjust weekday so Sunday is 0 for the Grid
    final preMonthDays = firstWeekday == 7 ? 0 : firstWeekday;

    final List<String> weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${_monthName(_currentMonthDate.month)} ${_currentMonthDate.year}',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded, color: Colors.white54),
                  onPressed: _previousMonth,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: _goToToday,
                  child: const Text('Today', style: TextStyle(color: Color(0xFFFF2D55), fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded, color: Colors.white54),
                  onPressed: _nextMonth,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            )
          ],
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: weekdays
              .map((day) => Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: TextStyle(color: Colors.white.withOpacity(0.5), fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1.0, 
          ),
          itemCount: preMonthDays + daysInMonth,
          itemBuilder: (context, index) {
            if (index < preMonthDays) return const SizedBox.shrink();

            final day = index - preMonthDays + 1;
            final gridDate = DateTime(_currentMonthDate.year, _currentMonthDate.month, day);
            
            final now = DateTime.now();
            final isToday = gridDate.year == now.year && gridDate.month == now.month && gridDate.day == now.day;
            final isSelected = gridDate.year == _selectedDate.year && gridDate.month == _selectedDate.month && gridDate.day == _selectedDate.day;
            
            // Find tasks for this day
            final tasksForDay = tasks.where((t) {
              if (t.dueDateTime == null) return false;
              return t.dueDateTime!.year == gridDate.year &&
                     t.dueDateTime!.month == gridDate.month &&
                     t.dueDateTime!.day == gridDate.day;
            }).toList();

            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedDate = gridDate;
                });
              },
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: isSelected ? const Color(0xFFFF2D55) : Colors.white.withOpacity(0.05), width: isSelected ? 2 : 1),
                  color: isSelected ? const Color(0xFFFF2D55).withOpacity(0.2) : (isToday ? const Color(0xFFFF2D55).withOpacity(0.1) : Colors.transparent),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          color: isToday || isSelected ? const Color(0xFFFF2D55) : Colors.white,
                          fontWeight: isToday || isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      // Render dots for tasks
                      if (tasksForDay.isNotEmpty)
                        Wrap(
                          spacing: 2,
                          runSpacing: 2,
                          children: tasksForDay.take(4).map((task) {
                            return Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: task.priority.color, // Color dot by priority
                              ),
                            );
                          }).toList(),
                        ),
                      if (tasksForDay.length > 4)
                        const Text('+', style: TextStyle(color: Colors.white54, fontSize: 8)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  String _monthName(int month) {
    const names = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return names[month - 1];
  }
}
