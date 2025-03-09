import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models/project.dart';
import '../widgets/path_selector.dart';
import 'editor_page.dart';
import '../services/file_system_service.dart';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';
import '../widgets/drawer.dart';

class ProjectPage extends StatefulWidget {
  const ProjectPage({super.key});

  @override
  State<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends State<ProjectPage> {
  bool _showPathSelector = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
  @override
  void initState() {
    super.initState();
    // Update to use MainScaffold's navigation instead of NavigationState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Set the navigation index to Projects (1) when this page is loaded
      MainScaffold.of(context)?.navigateTo(1);
    });
  }
  
  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: const Text('Projects'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () {
            _scaffoldKey.currentState?.openDrawer();
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.folder_open),
            tooltip: 'Set Projects Directory',
            onPressed: () {
              setState(() {
                _showPathSelector = true;
              });
            },
          ),
        ],
      ),
      drawer: const AppDrawer(selectedIndex: 1),
      body: _showPathSelector 
          ? _buildPathSelector()
          : _buildProjectsList(appState),
      floatingActionButton: _showPathSelector 
          ? null
          : FloatingActionButton(
              heroTag: 'project_fab',
              onPressed: () {
                // If using file system, ensure there's a root directory first
                if (appState.usingFileSystem) {
                  _showCreateLocalProjectDialog(context, appState);
                } else {
                  _showCreateProjectDialog(context, appState);
                }
              },
              child: const Icon(Icons.add),
            ),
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
            setState(() {
              _showPathSelector = false;
            });
          },
          onCancel: () {
            setState(() {
              _showPathSelector = false;
            });
          },
        ),
      ),
    );
  }

  Widget _buildProjectsList(AppState appState) {
    return FutureBuilder<List<Project>>(
      future: appState.getAllProjects(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        } else if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.folder_open, size: 64, color: AppTheme.darkTextSecondary),
                const SizedBox(height: 16),
                const Text('No projects directory selected'),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Select Projects Directory'),
                  onPressed: () {
                    setState(() {
                      _showPathSelector = true;
                    });
                  },
                ),
              ],
            ),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.folder_off, size: 64, color: AppTheme.darkTextSecondary),
                const SizedBox(height: 16),
                const Text('No projects available'),
                const SizedBox(height: 24),
                if (appState.usingFileSystem)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Change Projects Directory'),
                    onPressed: () {
                      setState(() {
                        _showPathSelector = true;
                      });
                    },
                  ),
              ],
            ),
          );
        } else {
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final project = snapshot.data![index];
              return _buildProjectCard(context, project, appState);
            },
          );
        }
      },
    );
  }

  Widget _buildProjectCard(BuildContext context, Project project, AppState appState) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Text(
              project.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(project.description),
            leading: CircleAvatar(
              backgroundColor: project.color.withOpacity(0.2),
              child: Icon(Icons.folder, color: project.color),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Tooltip(
                  message: 'Number of LaTeX documents',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.description, size: 16, color: AppTheme.darkTextSecondary),
                      const SizedBox(width: 4),
                      Text('${project.documents.length}', style: const TextStyle(color: AppTheme.darkTextSecondary)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (!appState.usingFileSystem)
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () {
                      // Implement edit project dialog in the future
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () {
                    _showDeleteConfirmationDialog(context, project, appState);
                  },
                ),
              ],
            ),
            onTap: () async {
              await appState.setCurrentProject(project);
              
              if (context.mounted) {
                // Navigate to the new editor page
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => EditorPage(project: project),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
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
              onPressed: () {
                Navigator.of(context).pop();
              },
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
    
    // Get the root directory path - directly access using FileSystemService
    final fileSystemService = FileSystemService();
    final rootPath = await fileSystemService.getProjectsRootPath();
    
    if (rootPath == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a projects directory first'),
          ),
        );
        setState(() {
          _showPathSelector = true;
        });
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
                  style: const TextStyle(fontSize: 12, color: AppTheme.darkTextSecondary),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (titleController.text.isNotEmpty) {
                    // Use FileSystemService to create the project
                    final fileSystemService = FileSystemService();
                    final project = await fileSystemService.createProject(
                      titleController.text, 
                      rootPath,
                    );
                    
                    if (project != null) {
                      // Refresh the project list
                      setState(() {});
                    } else {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Failed to create project or project already exists'),
                          ),
                        );
                      }
                    }
                    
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
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppTheme.error),
              onPressed: () async {
                if (appState.usingFileSystem) {
                  // Display a message that this feature is not implemented yet
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Remove from list not implemented yet'),
                    ),
                  );
                } else {
                  await appState.deleteProject(project.id);
                }
                Navigator.of(context).pop();
              },
              child: appState.usingFileSystem ? const Text('Remove') : const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
} 