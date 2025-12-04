import 'package:app/features/projects/application/services/recent_activity_service.dart';
import 'package:app/features/projects/domain/models/recent_activity.dart';

void main() async {
  print('Testing RecentActivityService...');
  
  final service = RecentActivityService();
  
  // Wait for initialization
  await Future.delayed(Duration(seconds: 1));
  
  // Test adding an activity
  final testActivity = RecentActivity(
    "Chat",
    "Test Project",
    "Ask",
    "test_chat",
    DateTime.now(),
  );
  
  print('Adding test activity...');
  await service.addRecentActivity(testActivity);
  
  // Check if activity was added
  final activities = service.getRecentActivities();
  print('Current activities count: ${activities.length}');
  
  if (activities.isNotEmpty) {
    print('SUCCESS: Recent activities are working!');
    print('First activity: ${activities.first.project} - ${activities.first.action}');
  } else {
    print('ERROR: Recent activities are still empty');
    print('Possible issues:');
    print('1. File path issues in RecentActivityService');
    print('2. Data persistence problems');
    print('3. Service initialization issues');
  }
}