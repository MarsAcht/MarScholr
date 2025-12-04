import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:app/app/app_state.dart';
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/projects/domain/models/recent_activity.dart';
import 'package:app/features/projects/presentation/widgets/path_selector.dart';
import 'package:app/features/projects/presentation/widgets/recent_activities_widget.dart';
import 'package:app/features/projects/presentation/widgets/chat_dashboard_widget.dart';
import 'package:app/features/projects/presentation/pages/project_page.dart';
import 'package:app/core/utils/dialog_utils.dart';
import 'package:app/core/utils/snackbar_utils.dart';
import 'package:app/app/navigation/tab_container.dart';
import 'package:app/core/theme/app_theme_extensions.dart';

import "package:app/features/chat/presentation/pages/chat_history_page.dart";
import "package:app/features/chat/presentation/pages/chat_page.dart";

Widget RecentActivityCard(RecentActivity recent_activity, AppState appState) {
  return FutureBuilder(
    future: appState.getAllProjects(),
    builder: (context, snapshot) {
      return Card(
        margin: EdgeInsets.all(context.spacing.xxs),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(
          alpha: context.alpha.a10,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.radius.xl),
          side: BorderSide(
            color: Theme.of(context).colorScheme.surfaceContainerHighest
                .withValues(alpha: context.alpha.a10),
            width: 1,
          ),
        ),
        child: InkWell(
          // onTap: () => _openProject(context, project, appState),
          child: Padding(
            padding: EdgeInsets.all(context.spacing.m),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: context.alpha.a10),
                  child: Icon(
                    recent_activity.type == "Project"
                        ? Icons.folder
                        : Icons.chat_bubble,
                    color: Theme.of(context).colorScheme.onSurface.withValues(
                      alpha: context.alpha.a70,
                    ),
                  ),
                ),
                SizedBox(width: context.spacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            // project.title,
                            recent_activity.project,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                context.radius.xl,
                              ),
                              side: BorderSide(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest
                                    .withValues(alpha: context.alpha.a10),
                                width: 1,
                              ),
                            ),

                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                recent_activity.action,
                                style: TextStyle(fontWeight: FontWeight.w100),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        recent_activity.file,
                        style: const TextStyle(fontWeight: FontWeight.w100),
                      ),
                      Text(
                        "~${DateTime.now().difference(recent_activity.time).inMinutes} minutes ago",

                        style: const TextStyle(fontWeight: FontWeight.w100),
                      ),
                    ],
                  ),
                ),
                // _buildDocumentCount(project),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class ProjectDashboardPage extends StatefulWidget {
  const ProjectDashboardPage({super.key});

  @override
  State<ProjectDashboardPage> createState() => _ProjectDashboardPageState();
}

class _ProjectDashboardPageState extends State<ProjectDashboardPage> {
  int page = 0;
  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return IndexedStack(
      index: page,
      children: [
        Scaffold(body: _buildProjectContent(appState)),
        Column(
          children: [
            _buildHeader(appState),
            // Padding(
            //   padding: const EdgeInsets.all(8.0),
            //   child: Align(
            //     alignment: Alignment.centerRight,
            //     child: ElevatedButton(
            //       onPressed:
            //           () => {
            //             setState(() {
            //               page = 0;
            //             }),
            //           },
            //       child: Text("Dashboard!"),
                // ),
              // ),
            // ),
            Expanded(child: _buildProjectsList(appState)),
            // Expanded(child: ProjectPage())
          ],
        ),
      ],
    );
  }

  Widget _buildProjectContent(AppState appState) {
    return Column(

      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with project info
        _buildHeader(appState),
        // Greatings and Project
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            width: double.infinity,
            child: Scrollable(
              viewportBuilder:
                  (context, offset) => Row(
                    children: [
                      Container(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Welcome Back!",
                              style: Theme.of(context).textTheme.titleSmall!.copyWith(
                                // fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withOpacity(0.8),
                                letterSpacing: 1.2,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              "continue to your research journey",
                              style: Theme.of(context).textTheme.titleSmall!.copyWith(
                                // fontSize: 28,
                                fontWeight: FontWeight.w100,
                                color: Theme.of(context).colorScheme.onSurface,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(child: Text("")),
                      // Align(
                      //   alignment: Alignment.centerRight,
                      //   child: Container(
                      //     child: ElevatedButton(
                      //       child: Text("Projects"),
                      //       onPressed:
                      //           () => {
                      //             setState(() {
                      //               page = 1;
                      //             }),
                      //           },
                      //     ),
                      //   ),
                      // ),
                    ],
                  ),
            ),
          ),
        ),
        // )
        Padding(
          padding: const EdgeInsets.only(left:8.0),
          child: Text("Projects"),
        ),
        // projects
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              width: double.infinity,
              // child: RecentActivitiesWidget(),
              child: _buildProjectsList(appState)
            ),
          ),
        ),

        // Chat Dashboard
        Padding(
          padding: const EdgeInsets.only(left:8.0),
          child: Text("AI Assistant"),
        ),
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: ChatDashboardWidget(),
          ),

        ),
        // Expanded(
        // child: _buildProjectsList(appState),
        // ),
      ],
    );
  }

  Widget _buildHeader(AppState appState) {
    return Container(
      height: context.sizes.headerHeight,
      padding: EdgeInsets.symmetric(vertical: 2, horizontal: context.spacing.m),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(
          alpha: context.alpha.a30,
        ),
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor, width: 0.3),
          top: BorderSide(color: Theme.of(context).dividerColor, width: 0.3),
        ),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/marscholr-icon.png', // Replace with the path to your image
            // height: 32,
            // width: 32,
            fit: BoxFit.cover,
          ),

          // Icon(
          //   Icons.folder,
          //   color: Theme.of(context).colorScheme.primary,
          // ),
          SizedBox(width: context.spacing.xs),
          Expanded(
            child:
            // Center(
            //   child:
            //   Text(
            //     'Dashboard',
            //     style: Theme.of(context).textTheme.titleMedium?.copyWith(
            //       fontWeight: FontWeight.bold,
            //   ),)
            // ,
            // ),
            Text(
              'Dashboard',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          _buildProjectCounter(appState),
          SizedBox(width: context.spacing.xs),
          _buildHeaderActions(),
        ],
      ),
    );
  }

  Widget _buildProjectCounter(AppState appState) {
    return FutureBuilder<List<Project>>(
      future: appState.getAllProjects(),
      builder: (context, snapshot) {
        final count = snapshot.hasData ? snapshot.data!.length : 0;
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.spacing.s,
            vertical: context.spacing.xs / 1.5,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHigh
                .withValues(alpha: context.alpha.a30),
            borderRadius: BorderRadius.circular(context.radius.xxl),
            border: Border.all(
              color: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: context.alpha.a20),
              width: 1,
            ),
          ),
          child: Text(
            '$count Projects',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeaderActions() {
    final appState = Provider.of<AppState>(context, listen: false);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () => setState(() {}),
          tooltip: 'Refresh Projects',
          iconSize: context.sizes.iconL,
        ),
        IconButton(
          icon: const Icon(Icons.folder_open),
          onPressed: _showPathSelectorDialog,
          tooltip: 'Set Projects Directory',
          iconSize: context.sizes.iconL,
        ),
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _handleCreateProject(context, appState),
          tooltip: 'Create New Project',
          iconSize: context.sizes.iconL,
        ),
      ],
    );
  }

  Widget _buildRecentActivity() {
    final recentActivities = []; // Your activity data

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Activity',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.search),
              style: IconButton.styleFrom(backgroundColor: Colors.transparent),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Activity Card
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white.withOpacity(0.05),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 32,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                // Gradient overlay
                // Positioned.fill(
                //   child: Container(
                //     decoration: const BoxDecoration(
                //       gradient: LinearGradient(
                //         begin: Alignment.topLeft,
                //         end: Alignment.bottomRight,
                //         colors: [
                //           Color(0xFF00C6FF).withOpacity(0.05),
                //           Colors.transparent,
                //           Color(0xFF9B30FF).withOpacity(0.05),
                //         ],
                //       ),
                //     ),
                //   ),
                // ),
                Column(
                  children: [
                    // for (int i = 0; i < recentActivities.length && i < 3; i++)
                    //   _buildActivityItem(recentActivities[i], i < 2),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showPathSelectorDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Theme.of(
            context,
          ).colorScheme.surface.withValues(alpha: 0.9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: Theme.of(
                context,
              ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Container(
            width: MediaQuery.of(context).size.width * 0.8,
            constraints: BoxConstraints(
              maxWidth: 500,
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: PathSelector(
              onPathSelected: (path) {
                final appState = Provider.of<AppState>(context, listen: false);
                appState.setProjectsRootPath(path);
                Navigator.of(context).pop();
                setState(() {}); // Refresh to show any new projects
              },
              onCancel: () => Navigator.of(context).pop(),
            ),
          ),
        );
      },
    );
  }

  // Projects
  Widget _buildProjectsList(AppState appState) {
    return FutureBuilder<List<Project>>(
      future: appState.getAllProjects(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildEmptyProjectsView(appState, snapshot.hasError);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(4),
          itemCount: snapshot.data!.length,
          itemBuilder:
              (context, index) =>
                  _buildProjectCard(context, snapshot.data![index], appState),
        );
      },
    );
  }

  Widget _buildEmptyProjectsView(AppState appState, bool hasError) {
    return Center(
      child: Card(
        elevation: 0,
        color: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasError ? Icons.folder_open : Icons.folder_off,
                size: 64,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 16),
              Text(
                hasError
                    ? 'No projects directory selected'
                    : 'No projects available',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.folder_open),
                label: Text(
                  appState.usingFileSystem
                      ? 'Change Projects Directory'
                      : 'Set Projects Directory',
                ),
                onPressed: () => _showPathSelectorDialog(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProjectCard(
    BuildContext context,
    Project project,
    AppState appState,
  ) {
    Decoration gradient = BoxDecoration(gradient:
        LinearGradient(
         begin: Alignment.topLeft,
         end: Alignment.bottomRight,
         colors: [
           Theme.of(context).colorScheme.primary.withOpacity(0.05),
           Colors.transparent,
           Colors.purple.withOpacity(0.05),
         ],
         // The stops are not specified in the CSS, but we can assume they are evenly distributed?
         // However, the CSS `via-transparent` is at the middle? Let's check: `from-brand/5 via-transparent to-purple/5`
         // In CSS, by default, the gradient is evenly distributed. So we can use three stops: 0.0, 0.5, 1.0
         stops: [0.0, 0.5, 1.0],

      ),);
    return
    Card(
      margin: EdgeInsets.all(context.spacing.xxs),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(
        alpha: context.alpha.a10,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.radius.xl),
        side: BorderSide(
          color: Theme.of(context).colorScheme.surfaceContainerHighest
              .withValues(alpha: context.alpha.a10),
          width: 1,
        ),
      ),
      child: Container(
        decoration: gradient,
        child: InkWell(
          onTap: () => _openProject(context, project, appState),
          child: Padding(
            padding: EdgeInsets.all(context.spacing.m),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: context.alpha.a10),
                  child: Icon(
                    Icons.folder,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                  ),
                ),
                SizedBox(width: context.spacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        project.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                _buildDocumentCount(project),
                if (!appState.usingFileSystem)
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _showNotImplementedSnackBar('Edit project'),
                  ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  iconSize: context.sizes.iconS,
                  onPressed: () => _showRenameProjectDialog(project, appState),
                  tooltip: 'Rename project',
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  iconSize: context.sizes.iconS,
                  onPressed:
                      () async => await _showDeleteConfirmationDialog(
                        context,
                        project,
                        appState,
                      ),
                  tooltip: 'Delete project',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentCount(Project project) {
    return Tooltip(
      message: 'Number of LaTeX documents',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.description,
            size: 16,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
          ),
          const SizedBox(width: 4),
          Text(
            '${project.documents.length}',
            style: TextStyle(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openProject(
    BuildContext context,
    Project project,
    AppState appState,
  ) async {
    await appState.setCurrentProject(project);

    if (context.mounted) {
      // Use TabContainer to open project in a new tab instead of Navigator.push
      final scaffoldState = TabContainer.of(context);
      scaffoldState?.openProjectTab(project);
    }
  }

  void _handleCreateProject(BuildContext context, AppState appState) {
    appState.usingFileSystem
        ? _showCreateLocalProjectDialog(context, appState)
        : _showCreateProjectDialog(context, appState);
  }

  void _showNotImplementedSnackBar(String feature) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$feature not implemented yet')));
  }

  void _showCreateProjectDialog(BuildContext context, AppState appState) {
    final titleController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            'Create New Project',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'Enter project title',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.isNotEmpty) {
                  await appState.createNewProject(titleController.text);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }

  void _showCreateLocalProjectDialog(
    BuildContext context,
    AppState appState,
  ) async {
    final titleController = TextEditingController();
    final rootPath = await appState.fileSystemService.getProjectsRootPath();

    if (rootPath == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a projects directory first'),
          ),
        );
        _showPathSelectorDialog();
      }
      return;
    }

    if (context.mounted) {
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Create New Project'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Project Name',
                    hintText: 'Enter project name',
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Project will be created in:\n$rootPath',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (titleController.text.isEmpty) return;

                  // Use AppState's createNewProject method to ensure listeners are notified
                  final project = await appState.createNewProject(
                    titleController.text,
                  );

                  if (project != null) {
                    // No need to call setState as AppState will notify listeners
                  } else if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Failed to create project or project already exists',
                        ),
                      ),
                    );
                  }

                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                child: const Text('Create'),
              ),
            ],
          );
        },
      );
    }
  }

  Future<void> _showRenameProjectDialog(
    Project project,
    AppState appState,
  ) async {
    final result = await DialogUtils.showInputDialog(
      context: context,
      title: 'Rename Project',
      labelText: 'Project Title',
      initialValue: project.title,
      actionButtonText: 'Rename',
    );

    if (result != null &&
        result.isNotEmpty &&
        result != project.title &&
        mounted) {
      await _renameProject(project, result, appState);
    }
  }

  Future<void> _renameProject(
    Project project,
    String newTitle,
    AppState appState,
  ) async {
    if (newTitle.isEmpty || newTitle == project.title) {
      return;
    }

    try {
      if (appState.usingFileSystem) {
        final response = await appState.fileSystemService.renameFolder(
          oldPath: project.id,
          newName: newTitle,
        );

        if (response.success) {
          setState(() {});

          // Update the tab title if this project is open
          if (mounted && response.newPath != null) {
            final scaffoldState = TabContainer.of(context);
            scaffoldState?.updateProjectTitle(
              project.id,
              response.newPath!,
              newTitle,
            );

            // Update the current project in AppState if it's the same project
            appState.updateCurrentProjectPath(
              project.id,
              response.newPath!,
              newTitle,
            );

            SnackBarUtils.showSuccess(
              context,
              'Project renamed to "$newTitle"',
            );
          }
        } else {
          if (mounted) {
            SnackBarUtils.showError(
              context,
              'Failed to rename project: ${response.message}',
            );
          }
        }
      } else {
        if (mounted) {
          SnackBarUtils.showWarning(
            context,
            'Rename not supported for non-file system projects',
          );
        }
      }
    } catch (e) {
      debugPrint('Error renaming project: $e');
      if (mounted) {
        SnackBarUtils.showError(context, 'Failed to rename project: $e');
      }
    }
  }

  Future<void> _showDeleteConfirmationDialog(
    BuildContext context,
    Project project,
    AppState appState,
  ) async {
    final result = await DialogUtils.showConfirmationDialog(
      context: context,
      title: 'Delete Project',
      content:
          'Are you sure you want to delete "${project.title}"? '
          'This will remove all documents associated with this project.',
      confirmButtonText: 'Delete',
      isDangerous: true,
    );

    if (result == true && mounted) {
      await appState.deleteProject(project.id);
    }
  }
}
