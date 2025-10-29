import 'dart:io';
import 'dart:convert';
import 'package:app/features/editor/domain/models/document.dart';
import 'package:app/features/projects/application/services/file_system_service.dart';
import 'package:app/features/projects/data/repositories/file_system_repository.dart';
import 'package:app/features/projects/application/services/file_operations_service.dart';
import 'package:app/features/projects/domain/models/recent_activity.dart';
import 'package:app/core/services/app_directories_service.dart';

class RecentActivityService {
  List<RecentActivity> recent_activities = [];
  FileSystemService fileSystemService = FileSystemService();
  FileOperationsService fileOperationsService = FileOperationsService(
    LocalFileSystemRepository(),
  );
  AppDirectoriesService appDirectoriesService = AppDirectoriesService();
  
  static const int recent_activities_limit = 20;
  static const String recent_activities_filename = 'recent_activities.json';

  RecentActivityService() {
    _initialize();
  }

  Future<void> _initialize() async {
    await readActivitiesFromFile();
  }

  Future<void> addRecentActivity(RecentActivity recent_activity) async {
    // Check if the same action happened
    bool foundSame = false;
    for (int i = 0; i < recent_activities.length; i++) {
      if (recent_activity.sameActionWith(recent_activities[i])) {
        // Remove the existing activity
        recent_activities.removeAt(i);
        foundSame = true;
        break;
      }
    }

    // Add the new activity at the beginning
    recent_activities.insert(0, recent_activity);

    // Limit the number of activities
    if (recent_activities.length > recent_activities_limit) {
      recent_activities = recent_activities.sublist(0, recent_activities_limit);
    }

    // Save to file
    await writeActivitiesToFile();
  }

  RecentActivity recentActivityFromJson(Map<String, dynamic> json) {
    return RecentActivity(
      json["type"],
      json["project"],
      json["action"],
      json["file"],
      DateTime.parse(json["time"]),
    );
  }

  Future<void> readActivitiesFromFile() async {
    try {
      final projectsDirResult = await appDirectoriesService.getProjectsDirectory();
      if (projectsDirResult.isFailure) {
        print('Failed to get projects directory: \${projectsDirResult.error}');
        return;
      }

      final filePath = '${projectsDirResult.data}/$recent_activities_filename';
      final file = File(filePath);

      if (await file.exists()) {
        final contents = await file.readAsString();
        final jsonData = jsonDecode(contents) as List<dynamic>;
        
        recent_activities = jsonData.map((item) => 
          recentActivityFromJson(item as Map<String, dynamic>)
        ).toList();
      }
    } catch (e) {
      print('Error reading recent activities: \$e');
      // Start with empty list if file doesn't exist or is corrupted
      recent_activities = [];
    }
  }

  Future<void> writeActivitiesToFile() async {
    try {
      final projectsDirResult = await appDirectoriesService.getProjectsDirectory();
      if (projectsDirResult.isFailure) {
        print('Failed to get projects directory: \${projectsDirResult.error}');
        return;
      }

      final filePath = '\${projectsDirResult.data}/\$recent_activities_filename';
      final file = File(filePath);

      // Convert activities to JSON
      final jsonData = recent_activities.map((activity) => activity.toJson()).toList();
      final jsonString = jsonEncode(jsonData);

      // Write to file
      await file.writeAsString(jsonString);
    } catch (e) {
      print('Error writing recent activities: \$e');
    }
  }

  Future<void> clearAllActivities() async {
    recent_activities.clear();
    await writeActivitiesToFile();
  }

  List<RecentActivity> getRecentActivities() {
    return List.from(recent_activities);
  }
}
