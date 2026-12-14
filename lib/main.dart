
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const StudentTaskManager());
}

class StudentTaskManager extends StatelessWidget {
  const StudentTaskManager({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Student Task Manager',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF315C9B),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),
      home: const HomePage(),
    );
  }
}

class Task {
  String id;
  String title;
  String subject;
  String description;
  String deadline;
  String status;

  Task({
    required this.id,
    required this.title,
    required this.subject,
    required this.description,
    required this.deadline,
    this.status = 'Pending',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subject': subject,
      'description': description,
      'deadline': deadline,
      'status': status,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'],
      title: map['title'],
      subject: map['subject'],
      description: map['description'],
      deadline: map['deadline'],
      status: map['status'],
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Task> tasks = [];

  String searchQuery = '';
  String selectedFilter = 'All';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadTasks();
  }

  Future<void> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTasks = prefs.getString('tasks');

    if (savedTasks != null) {
      try {
        final List decoded = jsonDecode(savedTasks);
        tasks = decoded
            .map((item) => Task.fromMap(item))
            .toList();
      } catch (e) {
        tasks = [];
      }
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> saveTasks() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'tasks',
      jsonEncode(tasks.map((task) => task.toMap()).toList()),
    );
  }

  List<Task> get filteredTasks {
    return tasks.where((task) {
      final matchesSearch =
          task.title.toLowerCase().contains(
                searchQuery.toLowerCase(),
              ) ||
          task.subject.toLowerCase().contains(
                searchQuery.toLowerCase(),
              );

      final matchesFilter =
          selectedFilter == 'All' ||
          task.status == selectedFilter;

      return matchesSearch && matchesFilter;
    }).toList()
      ..sort((a, b) => a.deadline.compareTo(b.deadline));
  }

  int get completedCount =>
      tasks.where((t) => t.status == 'Completed').length;

  int get pendingCount =>
      tasks.where((t) => t.status == 'Pending').length;

  int get progressCount =>
      tasks.where((t) => t.status == 'In Progress').length;

  Future<void> showTaskDialog({Task? task}) async {
    final result = await showDialog<Task>(
      context: context,
      barrierDismissible: false,
      builder: (context) => TaskFormDialog(task: task),
    );

    if (!mounted || result == null) return;

    setState(() {
      final index = tasks.indexWhere(
        (item) => item.id == result.id,
      );

      if (index != -1) {
        tasks[index] = result;
      } else {
        tasks.add(result);
      }
    });

    await saveTasks();
  }

  Future<void> deleteTask(Task task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text(
          'Are you sure you want to delete this task?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() {
        tasks.removeWhere((item) => item.id == task.id);
      });

      await saveTasks();

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('task_draft_${task.id}');
    }
  }

  Future<void> updateStatus(Task task, String status) async {
    setState(() {
      task.status = status;
    });

    await saveTasks();
  }

  Color statusColor(String status) {
    switch (status) {
      case 'Completed':
        return Colors.green;
      case 'In Progress':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  Widget summaryCard(
    String title,
    int count,
    Color color, {
    required double width,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9EDF3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF777F8C),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget taskCard(Task task) {
    final color = statusColor(task.status);

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE9EDF3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF263449),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_horiz),
                  onSelected: (value) {
                    if (value == 'Edit') {
                      showTaskDialog(task: task);
                    } else if (value == 'Delete') {
                      deleteTask(task);
                    } else {
                      updateStatus(task, value);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'Edit',
                      child: Text('Edit'),
                    ),
                    PopupMenuItem(
                      value: 'Pending',
                      child: Text('Set as Pending'),
                    ),
                    PopupMenuItem(
                      value: 'In Progress',
                      child: Text('Set as In Progress'),
                    ),
                    PopupMenuItem(
                      value: 'Completed',
                      child: Text('Set as Completed'),
                    ),
                    PopupMenuItem(
                      value: 'Delete',
                      child: Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
            Text(
              task.subject,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF315C9B),
                fontWeight: FontWeight.w500,
              ),
            ),
            if (task.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                task.description,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF737B87),
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 13),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 15,
                  color: Color(0xFF7C8490),
                ),
                const SizedBox(width: 7),
                Text(
                  task.deadline,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF737B87),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    task.status,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget emptyState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(35),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE9EDF3)),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 55,
              color: Color(0xFFB4BDCA),
            ),
            SizedBox(height: 14),
            Text(
              'No tasks found',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF344054),
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Add a task to get started.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF929AA6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget filterChip(String filter) {
    final selected = selectedFilter == filter;

    return Padding(
      padding: const EdgeInsets.only(right: 9),
      child: ChoiceChip(
        label: Text(filter),
        selected: selected,
        showCheckmark: false,
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFFDCE8FC),
        side: BorderSide(
          color: selected
              ? const Color(0xFF315C9B)
              : const Color(0xFFE1E5EB),
        ),
        labelStyle: TextStyle(
          color: selected
              ? const Color(0xFF315C9B)
              : const Color(0xFF697383),
          fontWeight:
              selected ? FontWeight.w600 : FontWeight.normal,
          fontSize: 13,
        ),
        onSelected: (value) {
          setState(() {
            selectedFilter = filter;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedTasks = filteredTasks;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Student Task Manager',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 21,
            color: Color(0xFF263449),
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTaskDialog(),
        backgroundColor: const Color(0xFFDCE8FC),
        foregroundColor: const Color(0xFF315C9B),
        elevation: 2,
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Task',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 700;
                  final padding = isWide ? 24.0 : 16.0;

                  final cardWidth = isWide
                      ? (constraints.maxWidth - padding * 2 - 30) / 4
                      : (constraints.maxWidth - padding * 2 - 10) / 2;

                  return Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.all(padding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Manage your school activities',
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF263449),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Keep track of your tasks and deadlines.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF858C98),
                              ),
                            ),
                            const SizedBox(height: 22),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                summaryCard(
                                  'Total',
                                  tasks.length,
                                  const Color(0xFF315C9B),
                                  width: cardWidth,
                                ),
                                summaryCard(
                                  'Pending',
                                  pendingCount,
                                  Colors.blue,
                                  width: cardWidth,
                                ),
                                summaryCard(
                                  'In Progress',
                                  progressCount,
                                  Colors.orange,
                                  width: cardWidth,
                                ),
                                summaryCard(
                                  'Completed',
                                  completedCount,
                                  Colors.green,
                                  width: cardWidth,
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            TextField(
                              decoration: InputDecoration(
                                hintText: 'Search tasks or subjects...',
                                hintStyle: const TextStyle(
                                  color: Color(0xFF9AA1AC),
                                  fontSize: 14,
                                ),
                                prefixIcon: const Icon(Icons.search),
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE9EDF3),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF315C9B),
                                  ),
                                ),
                              ),
                              onChanged: (value) {
                                setState(() {
                                  searchQuery = value;
                                });
                              },
                            ),
                            const SizedBox(height: 15),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  'All',
                                  'Pending',
                                  'In Progress',
                                  'Completed',
                                ].map(filterChip).toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: displayedTasks.isEmpty
                            ? emptyState()
                            : ListView.builder(
                                padding: EdgeInsets.fromLTRB(
                                  padding,
                                  0,
                                  padding,
                                  100,
                                ),
                                itemCount: displayedTasks.length,
                                itemBuilder: (context, index) {
                                  return taskCard(
                                    displayedTasks[index],
                                  );
                                },
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
    );
  }
}

// AUTOMATIC DRAFT SAVING AND RECOVERY

class TaskFormDialog extends StatefulWidget {
  final Task? task;

  const TaskFormDialog({
    super.key,
    this.task,
  });

  @override
  State<TaskFormDialog> createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends State<TaskFormDialog> {
  final formKey = GlobalKey<FormState>();

  late TextEditingController titleController;
  late TextEditingController subjectController;
  late TextEditingController descriptionController;

  late DateTime selectedDate;
  late String selectedStatus;

  late Future<SharedPreferences> prefsFuture;

  Future<void> saveQueue = Future<void>.value();

  bool isRestoring = true;
  bool draftRecovered = false;

  bool get isEditing => widget.task != null;

  String get draftKey =>
      'task_draft_${widget.task?.id ?? 'new'}';

  @override
  void initState() {
    super.initState();

    prefsFuture = SharedPreferences.getInstance();

    titleController = TextEditingController();
    subjectController = TextEditingController();
    descriptionController = TextEditingController();

    selectedDate = widget.task != null
        ? DateTime.parse(widget.task!.deadline)
        : DateTime.now().add(const Duration(days: 1));

    selectedStatus = widget.task?.status ?? 'Pending';

    restoreDraft();
  }

  Future<void> restoreDraft() async {
    final prefs = await prefsFuture;
    final savedDraft = prefs.getString(draftKey);

    if (!mounted) return;

    if (savedDraft != null) {
      try {
        final data = jsonDecode(savedDraft);

        titleController.text = data['title'] ?? '';
        subjectController.text = data['subject'] ?? '';
        descriptionController.text = data['description'] ?? '';

        selectedDate = DateTime.tryParse(
              data['deadline'] ?? '',
            ) ??
            selectedDate;

        final savedStatus = data['status'] ?? 'Pending';

        if ([
          'Pending',
          'In Progress',
          'Completed',
        ].contains(savedStatus)) {
          selectedStatus = savedStatus;
        }

        draftRecovered = true;
      } catch (e) {
        await prefs.remove(draftKey);
      }
    }

    if (mounted) {
      setState(() {
        isRestoring = false;
      });
    }
  }

  void saveDraft() {
    if (isRestoring || !mounted) return;

    final draftData = {
      'title': titleController.text,
      'subject': subjectController.text,
      'description': descriptionController.text,
      'deadline': selectedDate.toIso8601String(),
      'status': selectedStatus,
    };

    saveQueue = saveQueue.then((_) async {
      final prefs = await prefsFuture;
      await prefs.setString(
        draftKey,
        jsonEncode(draftData),
      );
    });
  }

  Future<void> saveTask() async {
    if (!formKey.currentState!.validate()) return;

    final formattedDate =
        '${selectedDate.year.toString().padLeft(4, '0')}-'
        '${selectedDate.month.toString().padLeft(2, '0')}-'
        '${selectedDate.day.toString().padLeft(2, '0')}';

    final newTask = Task(
      id: widget.task?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: titleController.text.trim(),
      subject: subjectController.text.trim(),
      description: descriptionController.text.trim(),
      deadline: formattedDate,
      status: selectedStatus,
    );

    await saveQueue;

    final prefs = await prefsFuture;
    await prefs.remove(draftKey);

    if (!mounted) return;

    Navigator.pop(context, newTask);
  }

  Future<void> pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() {
        selectedDate = picked;
      });

      saveDraft();
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    subjectController.dispose();
    descriptionController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      title: Text(
        isEditing ? 'Edit Task' : 'Add New Task',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Color(0xFF263449),
        ),
      ),
      content: isRestoring
          ? const SizedBox(
              width: 380,
              height: 100,
              child: Center(
                child: CircularProgressIndicator(),
              ),
            )
          : SingleChildScrollView(
              child: Form(
                key: formKey,
                child: SizedBox(
                  width: 380,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (draftRecovered)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F1FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.restore,
                                size: 18,
                                color: Color(0xFF315C9B),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Your previous draft has been restored.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF315C9B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      TextFormField(
                        controller: titleController,
                        onChanged: (_) => saveDraft(),
                        decoration: const InputDecoration(
                          labelText: 'Task Title',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Please enter a task title';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: subjectController,
                        onChanged: (_) => saveDraft(),
                        decoration: const InputDecoration(
                          labelText: 'Subject',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Please enter a subject';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: descriptionController,
                        onChanged: (_) => saveDraft(),
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Deadline'),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_month),
                          label: Text(
                            '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                          ),
                          onPressed: pickDeadline,
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: selectedStatus,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Pending',
                            child: Text('Pending'),
                          ),
                          DropdownMenuItem(
                            value: 'In Progress',
                            child: Text('In Progress'),
                          ),
                          DropdownMenuItem(
                            value: 'Completed',
                            child: Text('Completed'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              selectedStatus = value;
                            });

                            saveDraft();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
      actions: [
        TextButton(
          onPressed: isRestoring
              ? null
              : () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: isRestoring ? null : saveTask,
          child: Text(isEditing ? 'Update' : 'Save'),
        ),
      ],
    );
  }
}
