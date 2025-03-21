import 'package:flutter/material.dart';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';
import '../models/user_settings.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  @override
  void initState() {
    super.initState();
    // Removing the navigation call that was causing the issue
    // We don't need to force navigation to this page when it's loaded
    // as the MainScaffold will handle navigation properly
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: AppTheme.backgroundGradient,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.white.withOpacity(0.2),
          elevation: 0,
          title: Text(
            'Settings',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.text,
              fontSize: 18,
            ),
          ),
          automaticallyImplyLeading: false,
          leading:
              (() {
                final scaffoldState = MainScaffold.of(context);
                return scaffoldState != null
                    ? ValueListenableBuilder<bool>(
                      valueListenable: scaffoldState.sidebarVisibleNotifier,
                      builder: (context, isVisible, child) {
                        return IconButton(
                          icon: Icon(isVisible ? Icons.menu_open : Icons.menu),
                          onPressed: () {
                            scaffoldState.toggleSidebar();
                          },
                          tooltip: isVisible ? 'Hide sidebar' : 'Show sidebar',
                        );
                      },
                    )
                    : null;
              })(),
        ),
        body: FutureBuilder<UserSettings>(
          future: UserSettingsService.loadSettings(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Error loading settings: ${snapshot.error}',
                  style: TextStyle(color: AppTheme.warning),
                ),
              );
            }

            final settings = snapshot.data ?? UserSettings();
            return _buildSettingsContent(context, settings);
          },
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

    // Whether the API key is obscured
    bool isApiKeyObscured = true;

    return StatefulBuilder(
      builder: (context, setState) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(4.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              // API Settings Section
              _buildSectionHeader(context, 'API Settings'),
              const SizedBox(height: 8),

              Card(
                elevation: 0,
                color: Colors.white.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: Colors.white.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // API Key
                      Text(
                        'Siliconflow API Key',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.text,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),

                      TextField(
                        controller: apiKeyController,
                        decoration: InputDecoration(
                          hintText: 'Enter your API key',
                          filled: true,
                          fillColor: Colors.black.withOpacity(0.1),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8.0),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  isApiKeyObscured
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  color: AppTheme.textSecondary,
                                ),
                                onPressed: () {
                                  setState(() {
                                    isApiKeyObscured = !isApiKeyObscured;
                                  });
                                },
                                tooltip: isApiKeyObscured ? 'Show' : 'Hide',
                              ),
                              if (apiKeyController.text.isNotEmpty)
                                IconButton(
                                  icon: Icon(
                                    Icons.clear,
                                    color: AppTheme.textSecondary,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      apiKeyController.clear();
                                    });
                                  },
                                  tooltip: 'Clear',
                                ),
                            ],
                          ),
                        ),
                        obscureText: isApiKeyObscured,
                        onChanged: (value) {
                          // Update it immediately for better UX
                          settings = settings.copyWith(
                            siliconflowApiKey: value.isEmpty ? null : value,
                          );
                        },
                      ),

                      const SizedBox(height: 8),
                      Text(
                        'Your API key is stored locally on your device.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Model configuration section
                      Text(
                        'Model Configuration',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.text,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Model selection
                      _buildSettingField(
                        'Model',
                        modelController,
                        'Model identifier (e.g., Qwen/QwQ-32B)',
                      ),

                      const SizedBox(height: 8),

                      // Advanced parameters
                      ExpansionTile(
                        title: Text(
                          'Advanced Parameters',
                          style: TextStyle(color: AppTheme.text),
                        ),
                        iconColor: AppTheme.text,
                        collapsedIconColor: AppTheme.textSecondary,
                        backgroundColor: Colors.transparent,
                        collapsedBackgroundColor: Colors.transparent,
                        children: [
                          _buildSettingField(
                            'Max Tokens',
                            maxTokensController,
                            'Maximum number of tokens in response',
                            inputType: TextInputType.number,
                          ),
                          const SizedBox(height: 8),
                          _buildSettingField(
                            'Temperature',
                            temperatureController,
                            'Controls randomness (0.0-1.0)',
                            inputType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildSettingField(
                            'Top P',
                            topPController,
                            'Nucleus sampling parameter (0.0-1.0)',
                            inputType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildSettingField(
                            'Top K',
                            topKController,
                            'Number of highest probability tokens to consider',
                            inputType: TextInputType.number,
                          ),
                          const SizedBox(height: 8),
                          _buildSettingField(
                            'Frequency Penalty',
                            frequencyPenaltyController,
                            'Penalizes repeated tokens (0.0-2.0)',
                            inputType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // UI Settings Section - placeholder for future expansion
              // _buildSectionHeader(context, 'UI Settings'),

              // Save Button
              Center(
                child: ElevatedButton(
                  onPressed: () async {
                    // Parse numeric values
                    int? maxTokens = int.tryParse(maxTokensController.text);
                    double? temperature = double.tryParse(
                      temperatureController.text,
                    );
                    double? topP = double.tryParse(topPController.text);
                    int? topK = int.tryParse(topKController.text);
                    double? frequencyPenalty = double.tryParse(
                      frequencyPenaltyController.text,
                    );

                    // Create updated settings
                    final updatedSettings = settings.copyWith(
                      siliconflowApiKey:
                          apiKeyController.text.isEmpty
                              ? null
                              : apiKeyController.text,
                      siliconflowModel: modelController.text,
                      maxTokens: maxTokens ?? settings.maxTokens,
                      temperature: temperature ?? settings.temperature,
                      topP: topP ?? settings.topP,
                      topK: topK ?? settings.topK,
                      frequencyPenalty:
                          frequencyPenalty ?? settings.frequencyPenalty,
                    );

                    // Save settings
                    final success = await UserSettingsService.saveSettings(
                      updatedSettings,
                    );

                    // Show snackbar
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Settings saved successfully'),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Failed to save settings'),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text('Save Settings'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Helper for section headers
  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.text,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Divider(
              color: AppTheme.textSecondary.withOpacity(0.3),
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }

  // Helper for input fields
  Widget _buildSettingField(
    String label,
    TextEditingController controller,
    String hint, {
    TextInputType inputType = TextInputType.text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          child: Text(label + '\ \ ', style: TextStyle(color: AppTheme.text)),
        ),
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: AppTheme.textSecondary.withOpacity(0.5),
              ),
              filled: true,
              fillColor: Colors.black.withOpacity(0.1),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
            style: TextStyle(color: AppTheme.text),
            keyboardType: inputType,
          ),
        ),
      ],
    );
  }
}
