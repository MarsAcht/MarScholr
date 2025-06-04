import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models/project.dart';
import '../widgets/path_selector.dart';
import 'editor_page.dart';
import '../main_scaffold.dart';

class ProjectPage extends StatefulWidget {
  const ProjectPage({super.key});

  @override
  State<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends State<ProjectPage> {
  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).colorScheme.surface,
            Theme.of(context).colorScheme.surface,
          ],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: _buildAppBar(context),
        body: _buildProjectsList(appState),
        floatingActionButton: FloatingActionButton(
          heroTag: 'project_fab',
          onPressed: () => _handleCreateProject(context, appState),
          backgroundColor: Theme.of(
            context,
          ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
          child: Icon(
            Icons.add,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return AppBar(
      backgroundColor: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
      elevation: 0,
      title: Text(
        'Projects',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 18,
        ),
      ),
      automaticallyImplyLeading: false,
      leading: _buildSidebarToggle(context),
      actions: [_buildProjectCounter(appState), _buildAppBarActions()],
    );
  }

  Widget? _buildSidebarToggle(BuildContext context) {
    final scaffoldState = MainScaffold.of(context);
    if (scaffoldState == null) return null;

    return ValueListenableBuilder<bool>(
      valueListenable: scaffoldState.sidebarVisibleNotifier,
      builder: (context, isVisible, _) {
        return IconButton(
          icon: Icon(isVisible ? Icons.menu_open : Icons.menu),
          onPressed: scaffoldState.toggleSidebar,
          tooltip: isVisible ? 'Hide sidebar' : 'Show sidebar',
        );
      },
    );
  }

  Widget _buildProjectCounter(AppState appState) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Center(
        child: FutureBuilder<List<Project>>(
          future: appState.getAllProjects(),
          builder: (context, snapshot) {
            // Debug print to see what's in the snapshot
            // if (snapshot.hasData) {
            //   print(
            //     'Project Page - Projects List: ${snapshot.data!.length} projects',
            //   );
            // } else if (snapshot.hasError) {
            //   print('Project Page - Error getting projects: ${snapshot.error}');
            // }
            final count = snapshot.hasData ? snapshot.data!.length : 0;
            return RichText(
              text: TextSpan(
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.7),
                ),
                children: [
                  const TextSpan(
                    text: 'Project Count: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: '$count'),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAppBarActions() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh Projects',
          onPressed: () => setState(() {}),
        ),
        IconButton(
          icon: const Icon(Icons.folder_open),
          tooltip: 'Set Projects Directory',
          onPressed: () => _showPathSelectorDialog(),
        ),
        IconButton(
          icon: const Icon(Icons.settings),
          tooltip: 'Project Settings',
          onPressed: () => _showNotImplementedSnackBar('Settings'),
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
    return Card(
      margin: const EdgeInsets.all(4),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Theme.of(
            context,
          ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () => _openProject(context, project, appState),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
                child: Icon(
                  Icons.folder,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(width: 16),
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
                icon: const Icon(Icons.delete),
                onPressed:
                    () => _showDeleteConfirmationDialog(
                      context,
                      project,
                      appState,
                    ),
              ),
            ],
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
            ).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 4),
          Text(
            '${project.documents.length}',
            style: TextStyle(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.7),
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
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => EditorPage(project: project)),
      );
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

                  Navigator.of(context).pop();
                },
                child: const Text('Create'),
              ),
            ],
          );
        },
      );
    }
  }

  void _showDeleteConfirmationDialog(
    BuildContext context,
    Project project,
    AppState appState,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Project'),
          content: Text(
            'Are you sure you want to delete "${project.title}"? '
            'This will remove all documents associated with this project.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () async {
                await appState.deleteProject(project.id);
                Navigator.of(context).pop();
              },
              child: Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}
