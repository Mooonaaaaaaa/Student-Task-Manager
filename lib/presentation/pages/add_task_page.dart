import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/task_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../blocs/task/task_bloc.dart';
import '../blocs/task/task_event.dart';
import '../blocs/task/task_state.dart';

class AddTaskPage extends StatefulWidget {
  final TaskModel? taskToEdit;
  
  const AddTaskPage({super.key, this.taskToEdit});

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  TaskPriority _selectedPriority = TaskPriority.medium;
  DateTime? _selectedDueDateTime;

  @override
  void initState() {
    super.initState();
    if (widget.taskToEdit != null) {
      _titleController.text = widget.taskToEdit!.title;
      _descriptionController.text = widget.taskToEdit!.description;
      _selectedPriority = widget.taskToEdit!.priority;
      _selectedDueDateTime = widget.taskToEdit!.dueDateTime;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectDateAndTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDueDateTime ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: const Color(0xFFFF2D55),
                ),
          ),
          child: child!,
        );
      },
    );
    if (pickedDate != null) {
      if (!mounted) return;
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: _selectedDueDateTime != null 
            ? TimeOfDay.fromDateTime(_selectedDueDateTime!) 
            : TimeOfDay.now(),
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: Theme.of(context).colorScheme.copyWith(
                    primary: const Color(0xFFFF2D55),
                  ),
            ),
            child: child!,
          );
        },
      );
      if (pickedTime != null) {
        final newDateTime = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );
        
        // Add a 5 minute buffer because time passes while the user clicks OK in the UI
        if (newDateTime.isBefore(DateTime.now().subtract(const Duration(minutes: 5)))) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cannot select a past date & time.'),
              backgroundColor: Colors.redAccent,
            ),
          );
          return;
        }

        setState(() {
          _selectedDueDateTime = newDateTime;
        });
      }
    }
  }

  void _saveTask() {
    if (_formKey.currentState!.validate()) {
      if (_selectedDueDateTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a due date and time.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
      
      final userId = context.read<AuthRepository>().currentUserId;
      if (userId == null) return;

      final task = TaskModel(
        id: widget.taskToEdit?.id ?? const Uuid().v4(),
        userId: userId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        createdAt: widget.taskToEdit?.createdAt ?? DateTime.now(),
        dueDateTime: _selectedDueDateTime,
        priority: _selectedPriority,
        isCompleted: widget.taskToEdit?.isCompleted ?? false,
      );

      if (widget.taskToEdit != null) {
        context.read<TaskBloc>().add(UpdateTask(task));
      } else {
        context.read<TaskBloc>().add(AddTask(task));
      }

      Navigator.pop(context);
    }
  }

  // Custom styling for Glassmorphic text fields
  InputDecoration _buildInputDecoration(String label, String hint, IconData icon) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white24),
      labelStyle: const TextStyle(color: Colors.white54),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(bottom: 0.0), // default to 0
        child: Icon(icon, color: Colors.white54),
      ),
      filled: true,
      fillColor: const Color(0xFF544E58),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFFF2D55), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF190F1B),
      body: Stack(
        children: [
          // Subtle glow
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFFF2D55).withValues(alpha: 0.15),
                    const Color(0xFF190F1B).withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF544E58),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white10),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        widget.taskToEdit != null ? 'Edit Task' : 'New Task',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: BlocListener<TaskBloc, TaskState>(
                    listener: (context, state) {
                      if (state is TaskError) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(state.message),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: _titleController,
                              textInputAction: TextInputAction.next,
                              cursorColor: const Color(0xFFFF2D55),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18),
                              decoration: _buildInputDecoration('Task Title', 'e.g. Design UI', Icons.title_rounded),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter a title';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),
                            TextFormField(
                              controller: _descriptionController,
                              maxLines: 4,
                              textInputAction: TextInputAction.done,
                              cursorColor: const Color(0xFFFF2D55),
                              style: const TextStyle(color: Colors.white70),
                              decoration: _buildInputDecoration(
                                'Description',
                                'Task details and notes...',
                                Icons.notes_rounded,
                              ).copyWith(
                                prefixIcon: const Padding(
                                  padding: EdgeInsets.only(bottom: 60),
                                  child: Icon(Icons.notes_rounded, color: Colors.white54),
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            const Text(
                              'Task Priority',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<TaskPriority>(
                                style: ButtonStyle(
                                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                                    if (states.contains(WidgetState.selected)) {
                                      return const Color(0xFFFF2D55).withValues(alpha: 0.2);
                                    }
                                    return const Color(0xFF544E58);
                                  }),
                                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                                    if (states.contains(WidgetState.selected)) return Colors.white;
                                    return Colors.white54;
                                  }),
                                  side: WidgetStateProperty.all(BorderSide(
                                    color: Colors.white.withValues(alpha: 0.05),
                                  )),
                                ),
                                segments: TaskPriority.values.map((priority) {
                                  return ButtonSegment(
                                    value: priority,
                                    label: Text(
                                      priority.label,
                                      style: TextStyle(
                                        fontWeight: _selectedPriority == priority ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                    icon: Icon(
                                      Icons.flag_rounded,
                                      color: _selectedPriority == priority ? priority.color : Colors.white30,
                                    ),
                                  );
                                }).toList(),
                                selected: {_selectedPriority},
                                onSelectionChanged: (Set<TaskPriority> newSelection) {
                                  setState(() {
                                    _selectedPriority = newSelection.first;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(height: 32),
                            const Text(
                              'Due Date & Time',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            InkWell(
                              onTap: _selectDateAndTime,
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF544E58),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.05),
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_month_rounded,
                                      color: _selectedDueDateTime != null ? const Color(0xFFFF2D55) : Colors.white54,
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        _selectedDueDateTime != null
                                            ? DateFormat('MMMM dd, yyyy, h:mm a').format(_selectedDueDateTime!)
                                            : 'Set a deadline',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: _selectedDueDateTime != null ? Colors.white : Colors.white54,
                                          fontWeight: _selectedDueDateTime != null ? FontWeight.w600 : FontWeight.normal,
                                        ),
                                      ),
                                    ),
                                    if (_selectedDueDateTime != null)
                                      GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            _selectedDueDateTime = null;
                                          });
                                        },
                                        child: const Icon(Icons.close_rounded, color: Colors.white54, size: 20),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 48),
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _saveTask,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF2D55),
                                  foregroundColor: Colors.white,
                                  shadowColor: const Color(0xFFFF2D55).withValues(alpha: 0.5),
                                  elevation: 8,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                child: Text(
                                  widget.taskToEdit != null ? 'Update Task' : 'Save Task',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
}
