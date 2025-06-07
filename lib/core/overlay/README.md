# Overlay System Architecture

This overlay system provides a clean, extensible architecture for managing tabs and pages in the Flutter application. It replaces the previous hardcoded tab management with a flexible pattern that makes it easy to add new page types.

## Core Components

### 1. OverlayPage (Abstract Base Class)
- **File**: `overlay_page.dart`
- **Purpose**: Defines the interface that all overlay pages must implement
- **Key Methods**:
  - `buildContent()`: Returns the widget content for the overlay
  - `matches()`: Determines if this overlay matches given parameters (prevents duplicates)
  - `getStateKey()`: Provides unique key for IndexedStack state preservation
  - Lifecycle hooks: `onOpen()`, `onClose()`, `onActivate()`, `onDeactivate()`

### 2. OverlayManager (Manager Class)
- **File**: `overlay_manager.dart`
- **Purpose**: Centralized management of all overlays
- **Key Features**:
  - Factory pattern for overlay creation
  - Automatic priority-based ordering
  - State preservation with IndexedStack
  - Lifecycle management
  - Duplicate prevention

### 3. Overlay Implementations

#### Permanent Overlays (`implementations/permanent_overlays.dart`)
- `HomeOverlay`: Main landing page
- `ProjectsOverlay`: Project management page
- `ChatMenuOverlay`: Chat history/management page
- `SettingsOverlay`: Settings page

#### Dynamic Overlays
- `ProjectOverlay` (`implementations/project_overlay.dart`): Individual project editors with isolated state
- `ChatOverlay` (`implementations/chat_overlay.dart`): Individual chat conversations

### 4. Integration Layer
- **File**: `overlay_integration.dart`
- **Purpose**: Provides backward compatibility with existing VSCodeTabBar
- **Features**: Maintains all existing method signatures while using the new overlay system underneath

## Usage Examples

### Basic Setup
```dart
import 'package:your_app/core/overlay/overlay_system.dart';

// Create overlay manager with all factories registered
final overlayManager = createOverlayManager();

// Initialize with permanent overlays
overlayManager.initializePermanentOverlays(createPermanentOverlays());
```

### Opening Overlays
```dart
// Open a project tab
overlayManager.openOverlay('project', {
  'project': myProject,
  'projectId': myProject.id,
});

// Open a chat tab
overlayManager.openOverlay('chat', {
  'chatId': 'chat_123',
  'title': 'My Chat',
});
```

### Backward Compatibility (No Code Changes Required)
```dart
// Existing code continues to work unchanged:
final container = TabContainer.of(context);
container?.openProjectTab(project);
container?.openChatTab(chatId: 'chat_123');
```

## Adding New Page Types

### 1. Create Overlay Class
```dart
class MyNewOverlay extends OverlayPage {
  @override
  String get id => 'my-new-type';
  
  @override
  String get title => 'My New Page';
  
  @override
  Widget get icon => Icon(Icons.new_label);
  
  @override
  bool get removable => true;
  
  @override
  int get priority => 150;
  
  @override
  Widget buildContent(BuildContext context) {
    return MyNewPage();
  }
  
  @override
  String getStateKey() => 'my-new-state';
  
  @override
  bool matches(Map<String, dynamic> params) {
    // Define matching logic
    return params['type'] == 'my-new-type';
  }
}
```

### 2. Create Factory
```dart
class MyNewOverlayFactory extends OverlayFactory {
  @override
  String get type => 'my-new-type';
  
  @override
  OverlayPage create(Map<String, dynamic> params) {
    return MyNewOverlay(params: params);
  }
}
```

### 3. Register Factory
```dart
overlayManager.registerFactory('my-new-type', MyNewOverlayFactory());
```

### 4. Use It
```dart
overlayManager.openOverlay('my-new-type', {'param': 'value'});
```

## Key Benefits

1. **Consistent API**: All page types follow the same interface
2. **Easy Extension**: Adding new page types requires minimal code
3. **Reduced Code Duplication**: Common tab logic centralized in manager
4. **State Management**: Automatic lifecycle management with IndexedStack preservation
5. **Backward Compatibility**: Existing code continues to work unchanged
6. **Clean Architecture**: Factory pattern for overlay creation, separation of concerns

## Migration Path

### Phase 1: Drop-in Replacement (Complete)
- Replace `TabContainer` with `OverlayTabContainer` in main app
- All existing functionality works unchanged
- New overlay system runs underneath

### Phase 2: Gradual Migration (Optional)
- Start using overlay manager directly for new features
- Gradually migrate existing code to use overlay manager API
- Remove integration layer when ready

### Phase 3: Pure Overlay System (Future)
- Remove legacy `AppTab` and `TabType` classes
- Use overlay system directly throughout application

## Files Structure
```
lib/core/overlay/
├── overlay.dart                   # Main export file
├── overlay_page.dart              # Abstract base class + mixins
├── overlay_manager.dart           # Central manager
├── overlay_tab_container.dart     # Drop-in replacement for TabContainer
├── implementations/
│   ├── permanent_overlays.dart   # Generic StaticOverlay + predefined overlays
│   └── dynamic_overlays.dart     # Project and Chat overlays
└── README.md                     # This file
```

The overlay system is now ready for use and provides a solid foundation for extending the application with new page types while maintaining all existing functionality.