import 'package:flutter/material.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/core/theme/app_theme_extensions.dart';

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => const SettingsDialog(),
    );
  }

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: MediaQuery.of(context).size.width > 800 ? 100 : 20,
        vertical: 40,
      ),
      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 800,
          maxHeight: 700,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(context.radius.xxl),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: context.alpha.a10),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with close button
            Container(
              padding: EdgeInsets.all(context.spacing.l),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a30),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(context.radius.xxl),
                  topRight: Radius.circular(context.radius.xxl),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.settings,
                    color: Theme.of(context).colorScheme.primary,
                    size: context.sizes.iconL,
                  ),
                  SizedBox(width: context.spacing.s),
                  Text(
                    'Settings',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                    style: IconButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a50),
                    ),
                  ),
                ],
              ),
            ),
            
            // Content
            Expanded(
              child: FutureBuilder<UserSettings>(
                future: UserSettingsService.loadSettings(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading settings',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${snapshot.error}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }

                  final settings = snapshot.data ?? UserSettings();
                  return _buildSettingsContent(context, settings);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Build the settings content
  Widget _buildSettingsContent(BuildContext context, UserSettings settings) {
    final apiKeyController = TextEditingController(
      text: settings.siliconflowApiKey ?? '',
    );
    final modelController = TextEditingController(
      text: settings.siliconflowModel,
    );
    final maxTokensController = TextEditingController(
      text: settings.maxTokens.toString(),
    );
    final temperatureController = TextEditingController(
      text: settings.temperature.toString(),
    );
    final topPController = TextEditingController(
      text: settings.topP.toString(),
    );
    final topKController = TextEditingController(
      text: settings.topK.toString(),
    );
    final frequencyPenaltyController = TextEditingController(
      text: settings.frequencyPenalty.toString(),
    );

    // State variables
    bool isApiKeyObscured = true;
    bool isDarkMode = settings.darkMode;
    String selectedEditorTheme = settings.editorTheme;

    return StatefulBuilder(
      builder: (context, setState) {
        return SingleChildScrollView(
          padding: EdgeInsets.all(context.spacing.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Subtitle
              Text(
                'Configure your application preferences and AI chat settings',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                ),
              ),
              SizedBox(height: context.spacing.l),

              // AI Chat Settings Section
              _buildSettingsCard(
                context,
                title: 'AI Chat Settings',
                icon: Icons.smart_toy,
                children: [
                  // API Key Section
                  _buildSubsectionHeader(context, 'API Configuration'),
                  SizedBox(height: context.spacing.s),
                  
                  _buildInputField(
                    context,
                    label: 'Siliconflow API Key',
                    controller: apiKeyController,
                    hintText: 'Enter your API key',
                    obscureText: isApiKeyObscured,
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            isApiKeyObscured ? Icons.visibility : Icons.visibility_off,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          onPressed: () => setState(() => isApiKeyObscured = !isApiKeyObscured),
                          tooltip: isApiKeyObscured ? 'Show' : 'Hide',
                        ),
                        if (apiKeyController.text.isNotEmpty)
                          IconButton(
                            icon: Icon(
                              Icons.clear,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                            onPressed: () => setState(() => apiKeyController.clear()),
                            tooltip: 'Clear',
                          ),
                      ],
                    ),
                    onChanged: (value) {
                      settings = settings.copyWith(
                        siliconflowApiKey: value.isEmpty ? null : value,
                      );
                    },
                  ),
                  
                  SizedBox(height: context.spacing.xs),
                  _buildHelperText(context, 'Your API key is stored locally and never shared.'),
                  
                  SizedBox(height: context.spacing.l),
                  _buildSubsectionHeader(context, 'Model Configuration'),
                  SizedBox(height: context.spacing.s),
                  
                  _buildInputField(
                    context,
                    label: 'Model',
                    controller: modelController,
                    hintText: 'e.g., Qwen/QwQ-32B-Preview',
                  ),
                  
                  SizedBox(height: context.spacing.m),
                  
                  // Advanced Parameters in cleaner layout
                  ExpansionTile(
                    title: Text(
                      'Advanced Parameters',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 13,
                      ),
                    ),
                    subtitle: Text(
                      'Fine-tune model behavior',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                    iconColor: Theme.of(context).colorScheme.primary,
                    collapsedIconColor: Theme.of(context).colorScheme.onSurfaceVariant,
                    backgroundColor: Colors.transparent,
                    collapsedBackgroundColor: Colors.transparent,
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.only(top: context.spacing.m),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildCompactInputField(
                              context,
                              label: 'Max Tokens',
                              controller: maxTokensController,
                              hintText: '4096',
                              inputType: TextInputType.number,
                            ),
                          ),
                          SizedBox(width: context.spacing.m),
                          Expanded(
                            child: _buildCompactInputField(
                              context,
                              label: 'Temperature',
                              controller: temperatureController,
                              hintText: '0.7',
                              inputType: const TextInputType.numberWithOptions(decimal: true),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: context.spacing.m),
                      Row(
                        children: [
                          Expanded(
                            child: _buildCompactInputField(
                              context,
                              label: 'Top P',
                              controller: topPController,
                              hintText: '0.7',
                              inputType: const TextInputType.numberWithOptions(decimal: true),
                            ),
                          ),
                          SizedBox(width: context.spacing.m),
                          Expanded(
                            child: _buildCompactInputField(
                              context,
                              label: 'Top K',
                              controller: topKController,
                              hintText: '50',
                              inputType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: context.spacing.m),
                      _buildCompactInputField(
                        context,
                        label: 'Frequency Penalty',
                        controller: frequencyPenaltyController,
                        hintText: '0.5',
                        inputType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ],
                  ),
                ],
              ),

              SizedBox(height: context.spacing.l),

              // UI Settings Section
              _buildSettingsCard(
                context,
                title: 'Interface Settings',
                icon: Icons.palette,
                children: [
                  // Dark Mode Toggle
                  Row(
                    children: [
                      Icon(
                        Icons.dark_mode,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        size: 16,
                      ),
                      SizedBox(width: context.spacing.s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dark Mode',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'Use dark theme for the interface',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: isDarkMode,
                        onChanged: (value) {
                          setState(() => isDarkMode = value);
                          settings = settings.copyWith(darkMode: value);
                        },
                        activeColor: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Editor Theme Selection
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.code,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            size: 16,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Editor Theme',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(horizontal: context.spacing.m, vertical: context.spacing.xxs),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a30),
                          borderRadius: BorderRadius.circular(context.radius.xl),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline.withValues(alpha: context.alpha.a20),
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedEditorTheme,
                            items: const [
                              DropdownMenuItem(value: 'default', child: Text('Default')),
                              DropdownMenuItem(value: 'vs-dark', child: Text('VS Code Dark')),
                              DropdownMenuItem(value: 'github', child: Text('GitHub Light')),
                              DropdownMenuItem(value: 'monokai', child: Text('Monokai')),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => selectedEditorTheme = value);
                                settings = settings.copyWith(editorTheme: value);
                              }
                            },
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 13,
                            ),
                            dropdownColor: Theme.of(context).colorScheme.surface,
                            iconEnabledColor: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              SizedBox(height: context.spacing.l + context.spacing.s),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      label: const Text('Cancel'),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: context.spacing.m),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(context.radius.xl),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: context.spacing.m),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () => _saveSettings(
                        context,
                        settings,
                        apiKeyController,
                        modelController,
                        maxTokensController,
                        temperatureController,
                        topPController,
                        topKController,
                        frequencyPenaltyController,
                        isDarkMode,
                        selectedEditorTheme,
                      ),
                      icon: const Icon(Icons.save),
                      label: const Text('Save Settings'),
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: context.spacing.m),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(context.radius.xl),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: context.spacing.m),
            ],
          ),
        );
      },
    );
  }

  // Helper for settings cards
  Widget _buildSettingsCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.radius.xxl),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: context.alpha.a20),
          width: 1,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(context.spacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: Theme.of(context).colorScheme.primary,
                  size: 16,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  // Helper for subsection headers
  Widget _buildSubsectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  // Helper for input fields
  Widget _buildInputField(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType inputType = TextInputType.text,
    void Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 12,
          ),
        ),
        SizedBox(height: context.spacing.xs),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: inputType,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hintText,
            filled: true,
            fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a30),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.radius.xl),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.radius.xl),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
            ),
            suffixIcon: suffixIcon,
            contentPadding: EdgeInsets.symmetric(horizontal: context.spacing.m, vertical: context.spacing.m),
          ),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  // Helper for compact input fields (used in rows)
  Widget _buildCompactInputField(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    required String hintText,
    TextInputType inputType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 12,
          ),
        ),
          SizedBox(height: context.spacing.xs),
        TextField(
          controller: controller,
          keyboardType: inputType,
          decoration: InputDecoration(
            hintText: hintText,
            filled: true,
            fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a30),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.radius.xl),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.radius.xl),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: context.spacing.s, vertical: context.spacing.s),
          ),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // Helper for helper text
  Widget _buildHelperText(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontStyle: FontStyle.italic,
      ),
    );
  }

  // Save settings function
  Future<void> _saveSettings(
    BuildContext context,
    UserSettings settings,
    TextEditingController apiKeyController,
    TextEditingController modelController,
    TextEditingController maxTokensController,
    TextEditingController temperatureController,
    TextEditingController topPController,
    TextEditingController topKController,
    TextEditingController frequencyPenaltyController,
    bool isDarkMode,
    String selectedEditorTheme,
  ) async {
    // Validate and parse numeric values
    int? maxTokens = int.tryParse(maxTokensController.text);
    double? temperature = double.tryParse(temperatureController.text);
    double? topP = double.tryParse(topPController.text);
    int? topK = int.tryParse(topKController.text);
    double? frequencyPenalty = double.tryParse(frequencyPenaltyController.text);

    // Validate ranges
    if (temperature != null && (temperature < 0.0 || temperature > 2.0)) {
      _showValidationError(context, 'Temperature must be between 0.0 and 2.0');
      return;
    }
    if (topP != null && (topP < 0.0 || topP > 1.0)) {
      _showValidationError(context, 'Top P must be between 0.0 and 1.0');
      return;
    }
    if (frequencyPenalty != null && (frequencyPenalty < 0.0 || frequencyPenalty > 2.0)) {
      _showValidationError(context, 'Frequency Penalty must be between 0.0 and 2.0');
      return;
    }

    // Create updated settings
    final updatedSettings = settings.copyWith(
      siliconflowApiKey: apiKeyController.text.isEmpty ? "" : apiKeyController.text,
      siliconflowModel: modelController.text.isEmpty ? UserSettings.defaultModel : modelController.text,
      maxTokens: maxTokens ?? settings.maxTokens,
      temperature: temperature ?? settings.temperature,
      topP: topP ?? settings.topP,
      topK: topK ?? settings.topK,
      frequencyPenalty: frequencyPenalty ?? settings.frequencyPenalty,
      darkMode: isDarkMode,
      editorTheme: selectedEditorTheme,
    );

    // Save settings
    final success = await UserSettingsService.saveSettings(updatedSettings);

    // Show feedback and close dialog
    if (context.mounted) {
      if (success) {
        // Close the dialog first
        Navigator.of(context).pop();
        
        // Then show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Settings saved successfully'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.error, color: Colors.white),
                SizedBox(width: 12),
                Text('Failed to save settings'),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      }
    }
  }

  // Show validation error
  void _showValidationError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
