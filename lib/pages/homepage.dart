import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../services/dbhelper.dart';
import '../services/syncservice.dart';
import '../services/apiservice.dart';
import '../services/connectivityservice.dart';
import '../models/task.dart';
import 'loginpage.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final DBHelper dbHelper = DBHelper();
  final SyncService syncService = SyncService();
  final ApiService apiService = ApiService();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController descController = TextEditingController();

  String apiData = "";
  bool isConnected = true;
  bool isLoading = false;
  List<Map<String, dynamic>> tasks = [];

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    _loadTasks();
    ConnectivityService.onConnectivityChanged.listen((result) {
      setState(() {
        isConnected = result != ConnectivityResult.none;
      });
    });
  }

  Future<void> _checkConnectivity() async {
    final connected = await ConnectivityService.isConnected();
    setState(() {
      isConnected = connected;
    });
  }

  Future<void> _loadTasks() async {
    try {
      final taskList = await dbHelper.getTasks();
      setState(() {
        tasks = taskList;
      });
    } catch (e) {
      _showErrorSnackBar("Failed to load tasks");
    }
  }

  void addTask() async {
    if (titleController.text.trim().isEmpty || descController.text.trim().isEmpty) {
      _showErrorSnackBar("Please fill in all fields");
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      Task task = Task(
        title: titleController.text.trim(),
        description: descController.text.trim(),
      );

      await dbHelper.insertTask(task.toMap());

      titleController.clear();
      descController.clear();

      await _loadTasks();
      _showSuccessSnackBar("Task saved locally");
    } catch (e) {
      _showErrorSnackBar("Failed to save task");
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void syncTasks() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showErrorSnackBar("User not authenticated");
      return;
    }

    if (!isConnected) {
      _showErrorSnackBar("No internet connection");
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      await syncService.syncTasks(user.uid);
      await _loadTasks();
      _showSuccessSnackBar("Tasks synced to cloud");
    } catch (e) {
      _showErrorSnackBar("Failed to sync tasks");
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void loadApiData() async {
    if (!isConnected) {
      _showErrorSnackBar("No internet connection");
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final data = await apiService.fetchWeather();
      setState(() {
        apiData = data;
      });
      _showSuccessSnackBar("External data loaded successfully");
    } catch (e) {
      setState(() {
        apiData = "Failed to load external data";
      });
      _showErrorSnackBar("Failed to load external data");
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void deleteTask(int taskId) async {
    

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await syncService.deleteTaskEverywhere(user.uid, taskId, null);
        await _loadTasks();
        _showSuccessSnackBar("Task deleted successfully");
      }
    } catch (e) {
      _showErrorSnackBar("Failed to delete task");
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar("Failed to logout");
      }
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text("Dashboard"),
            const Spacer(),
            Icon(
              isConnected ? Icons.wifi : Icons.wifi_off,
              color: isConnected ? Colors.white : Colors.red,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadTasks,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isConnected ? Colors.green[50] : Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isConnected ? Colors.green[200]! : Colors.red[200]!,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isConnected ? Icons.check_circle : Icons.error,
                      color: isConnected ? Colors.green[600] : Colors.red[600],
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isConnected ? "Connected to Internet" : "No Internet Connection",
                      style: TextStyle(
                        color: isConnected ? Colors.green[600] : Colors.red[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.add_task, color: Theme.of(context).primaryColor),
                          const SizedBox(width: 8),
                          Text(
                            "Add New Task",
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: "Task Title",
                          prefixIcon: Icon(Icons.title),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descController,
                        decoration: const InputDecoration(
                          labelText: "Description",
                          prefixIcon: Icon(Icons.description),
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : addTask,
                          child: isLoading
                              ? const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Text("Saving..."),
                                  ],
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.save),
                                    SizedBox(width: 8),
                                    Text("Save Task (Offline)"),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isLoading ? null : syncTasks,
                      icon: const Icon(Icons.cloud_upload),
                      label: const Text("Sync to Cloud"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isLoading ? null : loadApiData,
                      icon: const Icon(Icons.cloud_download),
                      label: const Text("Load API Data"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              
              if (apiData.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.data_object, color: Theme.of(context).primaryColor),
                            const SizedBox(width: 8),
                            Text(
                              "External Data",
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue[200]!),
                          ),
                          child: Text(
                            apiData,
                            style: TextStyle(color: Colors.blue[800]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 20),

              
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.list, color: Theme.of(context).primaryColor),
                          const SizedBox(width: 8),
                          Text(
                            "Saved Tasks (${tasks.length})",
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      tasks.isEmpty
                          ? Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.inbox,
                                    size: 48,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "No tasks yet",
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: tasks.length,
                              itemBuilder: (context, index) {
                                final task = tasks[index];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Theme.of(context).primaryColor,
                                      child: Text(
                                        "${index + 1}",
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      task['title'] ?? 'No Title',
                                      style: const TextStyle(fontWeight: FontWeight.w500),
                                    ),
                                    subtitle: Text(
                                      task['description'] ?? 'No Description',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if ((task['synced'] ?? 0) == 1)
                                          const Icon(
                                            Icons.cloud_done,
                                            color: Colors.green,
                                            size: 20,
                                          )
                                        else
                                          const Icon(
                                            Icons.cloud_off,
                                            color: Colors.orange,
                                            size: 20,
                                          ),
                                        const SizedBox(width: 8),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete,
                                            color: Colors.red,
                                            size: 20,
                                          ),
                                          onPressed: () => deleteTask(task['id']),
                                          tooltip: 'Delete Task',
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}