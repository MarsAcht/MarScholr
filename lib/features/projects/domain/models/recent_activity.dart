import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/editor/domain/models/document.dart';

class RecentActivity {
  var type; // currently just
  var project; // currently just the project path, which is also the project id
  var action;
  var file; // currently just the path; There isn't a method to get Document from id,
  // which makes serialization difficult
  var time;

  RecentActivity(this.type, this.project, this.action, this.file, this.time);

  bool sameActionWith(RecentActivity recent_activity) {
    return (type == recent_activity.type &&
        project == recent_activity.project &&
        action == recent_activity.action &&
        file == recent_activity.file);
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'project': project,
      'action': action,
      'file': file,
      'time': time.toIso8601String(),
    };
  }
}
