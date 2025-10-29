import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:app/app/app_state.dart';
import 'package:app/features/projects/domain/models/recent_activity.dart';
import 'package:app/features/projects/application/services/recent_activity_service.dart';
import 'package:app/core/theme/app_theme_extensions.dart';

class RecentActivitiesWidget extends StatefulWidget {
  const RecentActivitiesWidget({super.key});

  @override
  State<RecentActivitiesWidget> createState() => _RecentActivitiesWidgetState();
}

class _RecentActivitiesWidgetState extends State<RecentActivitiesWidget> {
  late RecentActivityService _recentActivityService;
  List<RecentActivity> _activities = [];

  @override
  void initState() {
    super.initState();
    _recentActivityService = RecentActivityService();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    try {
      await _recentActivityService.readActivitiesFromFile();
      final activities = _recentActivityService.getRecentActivities();
      if (mounted) {
        setState(() {
          _activities = activities;
        });
      }
    } catch (e) {
      debugPrint('Error loading activities: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: EdgeInsets.only(bottom: context.spacing.m),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Activities',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => _refreshActivities(),
                tooltip: 'Refresh activities',
                iconSize: context.sizes.iconS,
              ),
            ],
          ),
        ),

        // Activities List with Scrollable Container
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(context.radius.l),
              border: Border.all(
                color: Theme.of(context).colorScheme.surfaceContainerHighest
                    .withValues(alpha: context.alpha.a20),
                width: 1,
              ),
            ),
            child:

               _buildActivitiesList(appState),
            // ClipRRect(
            //   borderRadius: BorderRadius.circular(context.radius.l),
            //   child:
            //    _buildActivitiesList(appState),
            // ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivitiesList(AppState appState) {
    if (_activities.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.separated(
      padding: EdgeInsets.all(context.spacing.s),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _activities.length,
      separatorBuilder: (context, index) => SizedBox(height: context.spacing.xs),
      itemBuilder: (context, index) => RecentActivityCard(
        activity: _activities[index],
        appState: appState,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(
                alpha: context.alpha.a30,
              ),
            ),
            SizedBox(height: context.spacing.m),
            Text(
              'No recent activities',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(
                  alpha: context.alpha.a50,
                ),
              ),
            ),
            SizedBox(height: context.spacing.xs),
            Text(
              'Your project and chat activities will appear here',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(
                  alpha: context.alpha.a30,
                ),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _refreshActivities() {
    _loadActivities();
  }
}

class RecentActivityCard extends StatelessWidget {
  final RecentActivity activity;
  final AppState appState;

  const RecentActivityCard({
    super.key,
    required this.activity,
    required this.appState,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(
        alpha: context.alpha.a10,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.radius.l),
        side: BorderSide(
          color: Theme.of(context).colorScheme.surfaceContainerHighest
              .withValues(alpha: context.alpha.a10),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () => _handleActivityTap(context),
        borderRadius: BorderRadius.circular(context.radius.l),
        child: Padding(
          padding: EdgeInsets.all(context.spacing.m),
          child: Row(
            children: [
              // Activity Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _getIconColor(context),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getActivityIcon(),
                  color: Colors.white,
                  size: 20,
                ),
              ),
              SizedBox(width: context.spacing.m),
              
              // Activity Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Project and Action
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            activity.project,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: context.spacing.s),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.spacing.s,
                            vertical: context.spacing.xs / 2,
                          ),
                          decoration: BoxDecoration(
                            color: _getActionColor(context),
                            borderRadius: BorderRadius.circular(context.radius.m),
                          ),
                          child: Text(
                            activity.action,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: context.spacing.xs),
                    
                    // File and Time
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            activity.file,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface.withValues(
                                alpha: context.alpha.a70,
                              ),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: context.spacing.s),
                        Text(
                          _formatTimeAgo(activity.time),
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withValues(
                              alpha: context.alpha.a50,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getIconColor(BuildContext context) {
    switch (activity.type) {
      case 'Project':
        return Theme.of(context).colorScheme.primary;
      case 'Chat':
        return Theme.of(context).colorScheme.secondary;
      default:
        return Theme.of(context).colorScheme.tertiary;
    }
  }

  Color _getActionColor(BuildContext context) {
    switch (activity.action) {
      case 'Edit':
        return Theme.of(context).colorScheme.primary;
      case 'Ask':
        return Theme.of(context).colorScheme.secondary;
      case 'Create':
        return Colors.green;
      default:
        return Theme.of(context).colorScheme.tertiary;
    }
  }

  IconData _getActivityIcon() {
    switch (activity.type) {
      case 'Project':
        return Icons.folder;
      case 'Chat':
        return Icons.chat_bubble;
      default:
        return Icons.history;
    }
  }

  String _formatTimeAgo(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  void _handleActivityTap(BuildContext context) {
    // Handle navigation based on activity type
    switch (activity.type) {
      case 'Project':
        // Navigate to the project
        _openProject(context);
        break;
      case 'Chat':
        // Navigate to the chat
        _openChat(context);
        break;
      default:
        // Do nothing for other types
        break;
    }
  }

  void _openProject(BuildContext context) {
    // TODO: Implement project navigation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Opening project: ${activity.project}')),
    );
  }

  void _openChat(BuildContext context) {
    // TODO: Implement chat navigation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Opening chat for: ${activity.project}')),
    );
  }
}
