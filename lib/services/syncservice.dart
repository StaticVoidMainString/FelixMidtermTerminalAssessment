import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dbhelper.dart';
import 'connectivityservice.dart';

class SyncService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  Future<void> syncTasks(String userId) async {
    try {
      // Check connectivity first
      final isConnected = await ConnectivityService.isConnected();
      if (!isConnected) {
        throw 'No internet connection available';
      }

      final db = await DBHelper().db;
      final tasks = await db.query('tasks', where: 'synced = 0');

      if (tasks.isEmpty) {
        return; // No tasks to sync
      }

      // Sync each task to Firestore
      for (var task in tasks) {
        try {
          // Create a copy of the task without the local id for Firestore
          Map<String, dynamic> taskData = Map.from(task);
          taskData.remove('id'); // Remove local SQLite id
          
          await _firestore
              .collection('users')
              .doc(userId)
              .collection('tasks')
              .add(taskData);

          // Mark task as synced in local database
          await db.update(
            'tasks',
            {'synced': 1},
            where: 'id = ?',
            whereArgs: [task['id']],
          );
        } catch (e) {
          // Continue with other tasks even if one fails
          debugPrint('Failed to sync task ${task['id']}: $e');
          continue;
        }
      }
    } catch (e) {
      throw 'Failed to sync tasks: ${e.toString()}';
    }
  }

  Future<List<Map<String, dynamic>>> getCloudTasks(String userId) async {
    try {
      final isConnected = await ConnectivityService.isConnected();
      if (!isConnected) {
        throw 'No internet connection available';
      }

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('tasks')
          .get();

      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data();
        data['cloudId'] = doc.id; // Add Firestore document ID
        return data;
      }).toList();
    } catch (e) {
      throw 'Failed to fetch cloud tasks: ${e.toString()}';
    }
  }

  Future<void> deleteCloudTask(String userId, String cloudTaskId) async {
    try {
      final isConnected = await ConnectivityService.isConnected();
      if (!isConnected) {
        throw 'No internet connection available';
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('tasks')
          .doc(cloudTaskId)
          .delete();
    } catch (e) {
      throw 'Failed to delete cloud task: ${e.toString()}';
    }
  }

  Future<void> deleteTaskEverywhere(String userId, int localTaskId, String? cloudTaskId) async {
    try {
      // Delete from local database first
      final db = await DBHelper().db;
      await db.delete(
        'tasks',
        where: 'id = ?',
        whereArgs: [localTaskId],
      );

      // Delete from Firestore if it was synced
      if (cloudTaskId != null && cloudTaskId.isNotEmpty) {
        final isConnected = await ConnectivityService.isConnected();
        if (isConnected) {
          await _firestore
              .collection('users')
              .doc(userId)
              .collection('tasks')
              .doc(cloudTaskId)
              .delete();
        }
      }
    } catch (e) {
      throw 'Failed to delete task: ${e.toString()}';
    }
  }
}