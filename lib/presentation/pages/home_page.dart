import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/auth_repository.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'add_task_page.dart';
import 'login_page.dart';

// Views
import 'views/dashboard_view.dart';
import 'views/my_tasks_view.dart';
import 'views/calendar_view.dart';
import 'views/settings_view.dart';
import '../widgets/top_bar_widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late String? _userId;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _userId = context.read<AuthRepository>().currentUserId;
  }

  Stream<QuerySnapshot> _getTasksStream() {
    if (_userId == null) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('tasks')
        .where('userId', isEqualTo: _userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF544E58),
        title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        content: const Text(
          'Are you sure you want to log out of your account?',
          style: TextStyle(color: Colors.white70),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.white10),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<AuthBloc>().add(LoggedOut());
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF2D55),
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _showProfileOptions() {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    final nameController = TextEditingController(text: user?.displayName ?? '');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF544E58),
        title: const Text('Profile Options', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.white10),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Edit your display name:',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF2E2430),
                hintText: 'Enter your name',
                hintStyle: const TextStyle(color: Colors.white24),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // close profile dialog
              _handleLogout(); // show logout dialog
            },
            child: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isNotEmpty) {
                 await user?.updateDisplayName(nameController.text.trim());
                 if (mounted) {
                   setState(() {}); // refresh UI
                   Navigator.pop(context);
                 }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF2D55),
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF190F1B),
      drawer: MediaQuery.of(context).size.width < 800
          ? Drawer(
              backgroundColor: const Color(0xFF2E2430),
              child: _buildSidebar(isDesktop: false),
            )
          : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 800) {
            return Row(
              children: [
                _buildSidebar(isDesktop: true),
                Expanded(child: _buildMainContent()),
              ],
            );
          } else {
            return Column(
              children: [
                if (MediaQuery.of(context).size.width < 800) ...[
                  AppBar(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    iconTheme: const IconThemeData(color: Colors.white),
                    actions: const [
                      RealTimeClockWidget(),
                      SizedBox(width: 8),
                      WeatherWidget(),
                      SizedBox(width: 16),
                    ],
                  )
                ],
                Expanded(child: _buildMainContent()),
              ],
            );
          }
        },
      ),
      floatingActionButton: _selectedIndex == 0 || _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTaskPage())),
              backgroundColor: const Color(0xFFFF2D55),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('New task'),
            )
          : null,
    );
  }

  Widget _buildSidebar({required bool isDesktop}) {
    return Container(
      width: isDesktop ? 220 : null,
      color: const Color(0xFF2E2430),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 32),
            // Logo Segment
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF2D55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.school_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Student Task\nManager',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, height: 1.1),
                ),
              ],
            ),
            const SizedBox(height: 48),
            
            _buildNavItem(Icons.dashboard_rounded, 'Dashboard', 0, isDesktop),
            _buildNavItem(Icons.format_list_bulleted_rounded, 'My Tasks', 1, isDesktop),
            _buildNavItem(Icons.calendar_month_rounded, 'Calendar', 2, isDesktop),
            _buildNavItem(Icons.settings_rounded, 'Settings', 3, isDesktop),
            
            const Spacer(),
            
            // Logout Profile Item
            InkWell(
              onTap: _showProfileOptions,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF9A1A9),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          (firebase_auth.FirebaseAuth.instance.currentUser?.displayName?.isNotEmpty == true) 
                              ? firebase_auth.FirebaseAuth.instance.currentUser!.displayName!.substring(0, 1).toUpperCase() 
                              : "U", 
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                        )
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            firebase_auth.FirebaseAuth.instance.currentUser?.displayName?.isNotEmpty == true 
                              ? firebase_auth.FirebaseAuth.instance.currentUser!.displayName! 
                              : 'User', 
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            firebase_auth.FirebaseAuth.instance.currentUser?.email ?? '', 
                            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.edit_rounded, color: Colors.white54, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index, bool isDesktop) {
    final isSelected = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedIndex = index;
          });
          if (!isDesktop) Navigator.pop(context); // close drawer
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFF2D55).withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, color: isSelected ? const Color(0xFFFF2D55) : Colors.white54, size: 22),
              const SizedBox(width: 16),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFFFF2D55) : Colors.white54,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    if (_userId == null) return const Center(child: CircularProgressIndicator());
    
    switch (_selectedIndex) {
      case 0:
        return DashboardView(
          tasksStream: _getTasksStream(),
          onViewAllTapped: () => setState(() => _selectedIndex = 1),
        );
      case 1:
        return MyTasksView(tasksStream: _getTasksStream());
      case 2:
        return CalendarView(tasksStream: _getTasksStream());
      case 3:
        return const SettingsView();
      default:
        return DashboardView(
          tasksStream: _getTasksStream(),
          onViewAllTapped: () => setState(() => _selectedIndex = 1),
        );
    }
  }
}
