import 'dart:io';
import 'package:app/features/editor/domain/models/document.dart';
import 'package:app/features/projects/application/services/file_system_service.dart';
import 'package:app/features/projects/data/repositories/file_system_repository.dart';
import 'package:app/features/projects/application/services/file_operations_service.dart';
import 'package:app/features/projects/domain/models/recent_activity.dart';

class RecentActivityService {
  List<RecentActivity> recent_activities = [];
  FileSystemService fileSystemService = FileSystemService();
  FileOperationsService fileOperationsService = FileOperationsService(
    LocalFileSystemRepository(),
  );
  String? appRootDir;
  String? recent_activities_file_path;
  int recent_activities_limit = 20;
  RecentActivityService() {
    fileOperationsService.getProjectsRootPath().then(
      (result) => appRootDir = result.data,
    );
    recent_activities_file_path = "${appRootDir}/recent_activities.json";
  }
  void addRecentActivity(RecentActivity recent_activity) {
    // 1. check if the same action happened
    for (int i = 0; i < recent_activities_limit; i++) {
      if (recent_activity.sameActionWith(recent_activities[i])) {
        // if same action happened, delete its occurance, which
        // can really just be once, each time
        // one activity is added, and at most one is taken out
        // and started wiht zero activity
        _shiftActivities(i);
      }
      if (i == recent_activities_limit - 1) {
        // if no same action found, do _shiftActivities at last slot
        _shiftActivities(i);
      }
    }
    // 2. add the new activity
    recent_activities[0] = recent_activity;
  }

  void _shiftActivities(int i) {
    for (int x = i; x > 0; x--) {
      recent_activities[i] = recent_activities[i - 1];
    }
  }

  RecentActivity RecentActivityfromJson(Map<String, dynamic> json) {
    return RecentActivity(
      json["type"],
      json["project"],
      json["action"],
      json["file"],
      DateTime.parse(json["time"]),
    );
  }
  void readActivitiesFromFile(){

  }
  void writeActivitiesToFile(){}
}
