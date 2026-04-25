import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../data/models/task_model.dart';
import '../../widgets/task_card.dart';
import '../../widgets/quote_widget.dart';

class DashboardView extends StatelessWidget {
  final Stream<QuerySnapshot> tasksStream;
  final VoidCallback onViewAllTapped;

  const DashboardView({
    super.key,
    required this.tasksStream,
    required this.onViewAllTapped,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        _buildHeader(context),
        _buildStatsRow(),
        _buildMiddleSection(context),
        _buildSectionTitle('Priority Tasks'),
        _buildTasksSection(),
        const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return const SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 40, 24, 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dashboard',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Welcome back! Here\'s your overview.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildStatsRow() {
    return SliverToBoxAdapter(
      child: StreamBuilder<QuerySnapshot>(
        stream: tasksStream,
        builder: (context, snapshot) {
          int totalCompleted = 0;
          int totalPending = 0;
          int completionRate = 0;

          if (snapshot.hasData && snapshot.data != null) {
            final docs = snapshot.data!.docs;
            final tasks = docs.map((doc) => TaskModel.fromMap(doc.data() as Map<String, dynamic>)).toList();
            
            totalCompleted = tasks.where((t) => t.isCompleted).length;
            totalPending = tasks.where((t) => !t.isCompleted).length;
            
            if (tasks.isNotEmpty) {
              completionRate = ((totalCompleted / tasks.length) * 100).round();
            }
          }

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildStatCard(Icons.check_circle_rounded, '$totalCompleted', 'Tasks Completed', const Color(0xFF22C55E)),
                  const SizedBox(width: 16),
                  _buildStatCard(Icons.access_time_filled_rounded, '$totalPending', 'Pending Tasks', const Color(0xFFF59E0B)),
                  const SizedBox(width: 16),
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseAuth.instance.currentUser != null 
                        ? FirebaseFirestore.instance.collection('user_stats').doc(FirebaseAuth.instance.currentUser!.uid).snapshots()
                        : const Stream.empty(),
                    builder: (context, statsSnapshot) {
                      int streak = 0;
                      if (statsSnapshot.hasData && statsSnapshot.data != null && statsSnapshot.data!.exists) {
                        streak = (statsSnapshot.data!.data() as Map<String, dynamic>)['currentStreak'] ?? 0;
                      }
                      return _buildStatCard(Icons.local_fire_department_rounded, '$streak', 'Day Streak', const Color(0xFFF9A1A9));
                    }
                  ),
                  const SizedBox(width: 16),
                  _buildStatCard(Icons.percent_rounded, '$completionRate%', 'Completion Rate', const Color(0xFF06B6D4)),
                ],
              ),
            ),
          );
        }
      ),
    );
  }

  Widget _buildStatCard(IconData icon, String value, String label, Color color) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2E2430),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              Text(
                value,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.6)),
          ),
        ],
      ),
    );
  }

  Widget _buildMiddleSection(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 800;
    
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
        child: isDesktop 
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  flex: 4,
                  child: QuoteWidget(),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 5,
                  child: _RealTimeClockAndScheduleWidget(tasksStream: tasksStream),
                ),
              ],
            )
          : Column(
              children: [
                const QuoteWidget(),
                const SizedBox(height: 16),
                _RealTimeClockAndScheduleWidget(tasksStream: tasksStream),
              ],
            ),
      ),
    );
  }


  Widget _buildSectionTitle(String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            GestureDetector(
              onTap: onViewAllTapped,
              child: const Text(
                'View All',
                style: TextStyle(color: Color(0xFFFF2D55), fontSize: 14, fontWeight: FontWeight.w600),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildTasksSection() {
    return SliverToBoxAdapter(
      child: StreamBuilder<QuerySnapshot>(
        stream: tasksStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: Color(0xFFFF2D55))));
          }
          if (snapshot.hasError) {
             return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("Error loading tasks", style: TextStyle(color: Colors.white54))));
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(40.0),
                child: Text("No tasks yet. Click + New Task to begin.", style: TextStyle(color: Colors.white54)),
              ),
            );
          }
          
          final tasks = docs.map((doc) => TaskModel.fromMap(doc.data() as Map<String, dynamic>)).toList();
          

          tasks.sort((a, b) {
            if (a.isCompleted == b.isCompleted) {
              if (a.dueDateTime == null && b.dueDateTime == null) return 0;
              if (a.dueDateTime == null) return 1;
              if (b.dueDateTime == null) return -1;
              return a.dueDateTime!.compareTo(b.dueDateTime!);
            }
            return a.isCompleted ? 1 : -1;
          });

          return ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            itemCount: tasks.length > 5 ? 5 : tasks.length,
            itemBuilder: (context, index) {
              return TaskCard(task: tasks[index]);
            },
          );
        },
      ),
    );
  }
}

class _RealTimeClockAndScheduleWidget extends StatefulWidget {
  final Stream<QuerySnapshot> tasksStream;
  const _RealTimeClockAndScheduleWidget({required this.tasksStream});

  @override
  State<_RealTimeClockAndScheduleWidget> createState() => _RealTimeClockAndScheduleWidgetState();
}

class _RealTimeClockAndScheduleWidgetState extends State<_RealTimeClockAndScheduleWidget> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF2E2430),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              "Today's Schedule",
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 20),
          StreamBuilder<QuerySnapshot>(
            stream: widget.tasksStream,
            builder: (context, snapshot) {
               if (!snapshot.hasData || snapshot.hasError) {
                 return const Center(child: Text("Loading schedule...", style: TextStyle(color: Colors.white54, fontSize: 12)));
               }

               final docs = snapshot.data!.docs;
               final allTasks = docs.map((d) => TaskModel.fromMap(d.data() as Map<String, dynamic>)).toList();
               
               final now = DateTime.now();
               final today = DateTime(now.year, now.month, now.day);
               
               List<TaskModel> todayTasks = allTasks.where((task) {
                 if (task.dueDateTime == null || task.isCompleted) return false;
                 final taskDueDay = DateTime(task.dueDateTime!.year, task.dueDateTime!.month, task.dueDateTime!.day);
                 return taskDueDay.isAtSameMomentAs(today);
               }).toList();

               todayTasks.sort((a, b) => a.dueDateTime!.compareTo(b.dueDateTime!));

               if (todayTasks.isEmpty) {
                 return const Padding(
                   padding: EdgeInsets.symmetric(vertical: 20),
                   child: Center(child: Text("Your schedule is free today!", style: TextStyle(color: Colors.white54, fontSize: 13))),
                 );
               }

               return Column(
                 children: todayTasks.take(3).map((task) {
                   final hourMap = task.dueDateTime!.hour > 12 ? "\nPM" : "\nAM";
                   final hr = task.dueDateTime!.hour > 12 ? (task.dueDateTime!.hour - 12).toString().padLeft(2,'0') : task.dueDateTime!.hour.toString().padLeft(2,'0');
                   final min = task.dueDateTime!.minute.toString().padLeft(2,'0');
                   return Padding(
                     padding: const EdgeInsets.only(bottom: 16),
                     child: _buildScheduleItem("$hr:$min$hourMap", task.title, "Due Today", task.priority.color),
                   );
                 }).toList(),
               );
            }
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleItem(String time, String title, String subtitle, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 50,
          child: Text(
            time, 
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12, height: 1.2),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }
}
