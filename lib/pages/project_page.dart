import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models/project.dart';
import '../widgets/path_selector.dart';
import 'editor_page.dart';
import '../services/file_system_service.dart';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';

class ProjectPage extends StatefulWidget {
  const ProjectPage({super.key});

  @override
  State<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends State<ProjectPage> {
  bool _showPathSelector = false;
  
  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _showPathSelector 
          ? _buildPathSelector()
          : _buildProjectsList(appState),
      floatingActionButton: _showPathSelector 
          ? null
          : FloatingActionButton(
              heroTag: 'project_fab',
              onPressed: () => _handleCreateProject(context, appState),
              child: const Icon(Icons.add),
            ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    return AppBar(
      title: const Text(
        'Projects',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.black87,
          fontSize: 20,
        ),
      ),
      automaticallyImplyLeading: false,
      leading: _buildSidebarToggle(context),
      actions: [
        _buildProjectCounter(appState),
        _buildAppBarActions(),
      ],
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
            final count = snapshot.hasData ? snapshot.data!.length : 0;
            return RichText(
              text: TextSpan(
                style: TextStyle(color: Colors.black.withOpacity(0.7)),
                children: [
                  const TextSpan(
                    text: 'Project Count: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: '$count'),
                ],
              ),
            );
          }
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
          onPressed: () => setState(() => _showPathSelector = true),
        ),
        IconButton(
          icon: const Icon(Icons.settings),
          tooltip: 'Project Settings',
          onPressed: () => _showNotImplementedSnackBar('Settings'),
        ),
      ],
    );
  }
  
  Widget _buildPathSelector() {
    return Center(
      child: Card(
        margin: const EdgeInsets.all(16),
        child: PathSelector(
          onPathSelected: (path) {
            final appState = Provider.of<AppState>(context, listen: false);
            appState.setProjectsRootPath(path);
            setState(() => _showPathSelector = false);
          },
          onCancel: () => setState(() => _showPathSelector = false),
        ),
      ),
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
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) => _buildProjectCard(context, snapshot.data![index], appState),
        );
      },
    );
  }

  Widget _buildEmptyProjectsView(AppState appState, bool hasError) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasError ? Icons.folder_open : Icons.folder_off, 
            size: 64, 
            color: AppTheme.textSecondary
          ),
          const SizedBox(height: 16),
          Text(hasError ? 'No projects directory selected' : 'No projects available'),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.folder_open),
            label: Text(appState.usingFileSystem 
              ? 'Change Projects Directory' 
              : 'Set Projects Directory'),
            onPressed: () => setState(() => _showPathSelector = true),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectCard(BuildContext context, Project project, AppState appState) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openProject(context, project, appState),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: project.color.withOpacity(0.2),
                child: Icon(Icons.folder, color: project.color),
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
                    if (project.description.isNotEmpty)
                      Text(project.description),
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
                onPressed: () => _showDeleteConfirmationDialog(context, project, appState),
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
          const Icon(Icons.description, size: 16, color: AppTheme.textSecondary),
          const SizedBox(width: 4),
          Text('${project.documents.length}', 
            style: const TextStyle(color: AppTheme.textSecondary)),
        ],
      ),
    );
  }

  Future<void> _openProject(BuildContext context, Project project, AppState appState) async {
    await appState.setCurrentProject(project);
    
    if (context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => EditorPage(project: project),
        ),
      );
    }
  }

  void _handleCreateProject(BuildContext context, AppState appState) {
    appState.usingFileSystem 
        ? _showCreateLocalProjectDialog(context, appState)
        : _showCreateProjectDialog(context, appState);
  }

  void _showNotImplementedSnackBar(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature not implemented yet')),
    );
  }

  void _showCreateProjectDialog(BuildContext context, AppState appState) {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();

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
                  labelText: 'Title',
                  hintText: 'Enter project title',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter project description',
                ),
                maxLines: 3,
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
                  await appState.createNewProject(
                    titleController.text,
                    descriptionController.text,
                  );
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

  void _showCreateLocalProjectDialog(BuildContext context, AppState appState) async {
    final titleController = TextEditingController();
    final fileSystemService = FileSystemService();
    final rootPath = await fileSystemService.getProjectsRootPath();
    
    if (rootPath == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a projects directory first')),
        );
        setState(() => _showPathSelector = true);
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
                Text('Project will be created in:\n$rootPath',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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
                  
                  final project = await fileSystemService.createProject(
                    titleController.text, 
                    rootPath,
                  );
                  
                  if (project != null) {
                    setState(() {});
                  } else if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Failed to create project or project already exists'),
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

  void _showDeleteConfirmationDialog(BuildContext context, Project project, AppState appState) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Project'),
          content: Text(
            appState.usingFileSystem
                ? 'Are you sure you want to remove "${project.title}" from the project list? '
                  'The actual files will not be deleted.'
                : 'Are you sure you want to delete "${project.title}"? '
                  'This will remove all documents associated with this project.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppTheme.error),
              onPressed: () async {
                if (appState.usingFileSystem) {
                  _showNotImplementedSnackBar('Remove from list');
                } else {
                  await appState.deleteProject(project.id);
                }
                Navigator.of(context).pop();
              },
              child: Text(appState.usingFileSystem ? 'Remove' : 'Delete'),
            ),
          ],
        );
      },
    );
  }
} 