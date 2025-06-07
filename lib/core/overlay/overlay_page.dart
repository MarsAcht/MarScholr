import 'package:flutter/material.dart';

/// Abstract base class for all overlay pages in the tab system
/// Provides a consistent interface for different page types
abstract class OverlayPage {
  /// Unique identifier for this overlay
  String get id;
  
  /// Display title for the tab
  String get title;
  
  /// Icon to display in the tab
  Widget get icon;
  
  /// Whether this tab can be closed by the user
  bool get removable;
  
  /// Priority for ordering (lower numbers appear first)
  /// Permanent tabs typically use 0-99, removable tabs use 100+
  int get priority;
  
  /// Build the content widget for this overlay
  Widget buildContent(BuildContext context);
  
  /// Get the state key for IndexedStack preservation
  /// Should be unique and stable for this overlay instance
  String getStateKey();
  
  /// Check if this overlay matches the given parameters
  /// Used to prevent duplicate tabs of the same content
  bool matches(Map<String, dynamic> params);
  
  /// Called when the overlay is first opened
  void onOpen() {}
  
  /// Called when the overlay is closed
  void onClose() {}
  
  /// Called when the overlay becomes the active tab
  void onActivate() {}
  
  /// Called when the overlay is no longer the active tab
  void onDeactivate() {}
  
  /// Called when the overlay needs to update its title or content
  void onUpdate(Map<String, dynamic> params) {}
  
  /// Whether this overlay can be updated with new parameters
  bool get isUpdatable => false;
  
  /// Whether this overlay should persist its state when deactivated
  bool get isPersistent => true;
  
  /// Whether this overlay supports search functionality
  bool get isSearchable => false;
}

/// Mixin for overlays that can be updated after creation
mixin UpdatableOverlay on OverlayPage {
  @override
  bool get isUpdatable => true;
}

/// Mixin for overlays that should preserve state
mixin PersistentOverlay on OverlayPage {
  @override
  bool get isPersistent => true;
}

/// Mixin for overlays that support search
mixin SearchableOverlay on OverlayPage {
  @override
  bool get isSearchable => true;
  
  /// Perform search within this overlay
  void search(String query) {}
  
  /// Clear search results
  void clearSearch() {}
}

/// Factory interface for creating overlay instances
abstract class OverlayFactory {
  /// Create a new overlay instance with the given parameters
  OverlayPage create(Map<String, dynamic> params);
  
  /// Get the overlay type identifier
  String get type;
}