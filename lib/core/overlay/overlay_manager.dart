import 'package:flutter/material.dart';
import 'overlay_page.dart';

/// Manages all overlay pages in the tab system
/// Provides unified tab lifecycle management, state preservation, and ordering
class OverlayManager extends ChangeNotifier {
  final List<OverlayPage> _overlays = [];
  int _activeIndex = 0;
  
  /// Registry of overlay factories for creating new instances
  final Map<String, OverlayFactory> _factories = {};
  
  // Getters
  List<OverlayPage> get overlays => List.unmodifiable(_overlays);
  int get activeIndex => _activeIndex;
  OverlayPage? get activeOverlay => _overlays.isNotEmpty ? _overlays[_activeIndex] : null;
  
  /// Register a factory for creating overlays of a specific type
  void registerFactory(String type, OverlayFactory factory) {
    _factories[type] = factory;
  }
  
  /// Open a new overlay or activate existing one if it matches
  /// Returns the index of the opened/activated overlay
  int openOverlay(String type, Map<String, dynamic> params) {
    final factory = _factories[type];
    if (factory == null) {
      throw ArgumentError('No factory registered for overlay type: $type');
    }
    
    // Check if an existing overlay matches these parameters
    final existingIndex = _findMatchingOverlay(type, params);
    if (existingIndex != -1) {
      // Update existing overlay if it's updatable
      final existing = _overlays[existingIndex];
      if (existing.isUpdatable) {
        existing.onUpdate(params);
      }
      activateOverlay(existingIndex);
      return existingIndex;
    }
    
    // Create new overlay
    final overlay = factory.create(params);
    
    // Find correct insertion position based on priority
    final insertIndex = _findInsertionIndex(overlay.priority);
    
    // Insert overlay and adjust active index if needed
    _overlays.insert(insertIndex, overlay);
    if (insertIndex <= _activeIndex) {
      _activeIndex++;
    }
    
    // Activate the new overlay
    activateOverlay(insertIndex);
    
    // Call lifecycle hook
    overlay.onOpen();
    
    notifyListeners();
    return insertIndex;
  }
  
  /// Close an overlay by index
  bool closeOverlay(int index) {
    if (index < 0 || index >= _overlays.length) return false;
    
    final overlay = _overlays[index];
    if (!overlay.removable) return false;
    
    // Call lifecycle hook
    overlay.onClose();
    
    // Remove overlay
    _overlays.removeAt(index);
    
    // Adjust active index
    if (index < _activeIndex) {
      _activeIndex--;
    } else if (index == _activeIndex) {
      // If we closed the active tab, activate the previous one or first available
      if (_overlays.isNotEmpty) {
        _activeIndex = _activeIndex >= _overlays.length ? _overlays.length - 1 : _activeIndex;
        _overlays[_activeIndex].onActivate();
      }
    }
    
    notifyListeners();
    return true;
  }
  
  /// Close an overlay by ID
  bool closeOverlayById(String id) {
    final index = _overlays.indexWhere((overlay) => overlay.id == id);
    return index != -1 ? closeOverlay(index) : false;
  }
  
  /// Activate an overlay by index
  void activateOverlay(int index) {
    if (index < 0 || index >= _overlays.length || index == _activeIndex) return;
    
    // Deactivate current overlay
    if (_activeIndex < _overlays.length) {
      _overlays[_activeIndex].onDeactivate();
    }
    
    // Activate new overlay
    _activeIndex = index;
    _overlays[_activeIndex].onActivate();
    
    notifyListeners();
  }
  
  /// Activate an overlay by ID
  void activateOverlayById(String id) {
    final index = _overlays.indexWhere((overlay) => overlay.id == id);
    if (index != -1) {
      activateOverlay(index);
    }
  }
  
  /// Update an overlay with new parameters
  bool updateOverlay(String id, Map<String, dynamic> params) {
    final overlay = _overlays.firstWhere(
      (overlay) => overlay.id == id,
      orElse: () => throw ArgumentError('Overlay not found: $id'),
    );
    
    if (!overlay.isUpdatable) return false;
    
    overlay.onUpdate(params);
    notifyListeners();
    return true;
  }
  
  /// Get all permanent (non-removable) overlays
  List<OverlayPage> get permanentOverlays => _overlays.where((overlay) => !overlay.removable).toList();
  
  /// Get all removable overlays
  List<OverlayPage> get removableOverlays => _overlays.where((overlay) => overlay.removable).toList();
  
  /// Check if an overlay with the given ID exists
  bool hasOverlay(String id) {
    return _overlays.any((overlay) => overlay.id == id);
  }
  
  /// Get overlay by ID
  OverlayPage? getOverlay(String id) {
    try {
      return _overlays.firstWhere((overlay) => overlay.id == id);
    } catch (e) {
      return null;
    }
  }
  
  /// Find matching overlay that accepts the same parameters
  int _findMatchingOverlay(String type, Map<String, dynamic> params) {
    for (int i = 0; i < _overlays.length; i++) {
      final overlay = _overlays[i];
      if (overlay.matches(params)) {
        return i;
      }
    }
    return -1;
  }
  
  /// Find the correct insertion index based on priority
  int _findInsertionIndex(int priority) {
    for (int i = 0; i < _overlays.length; i++) {
      if (_overlays[i].priority > priority) {
        return i;
      }
    }
    return _overlays.length;
  }
  
  /// Get the state key for the active overlay (for IndexedStack)
  String? getActiveStateKey() {
    return activeOverlay?.getStateKey();
  }
  
  /// Get state keys for all overlays (for IndexedStack children)
  List<String> getAllStateKeys() {
    return _overlays.map((overlay) => overlay.getStateKey()).toList();
  }
  
  /// Close all removable overlays
  void closeAllRemovableOverlays() {
    final removableIndices = <int>[];
    for (int i = 0; i < _overlays.length; i++) {
      if (_overlays[i].removable) {
        removableIndices.add(i);
      }
    }
    
    // Close from highest index to lowest to avoid index shifting issues
    for (int i = removableIndices.length - 1; i >= 0; i--) {
      closeOverlay(removableIndices[i]);
    }
  }
  
  /// Initialize with permanent overlays
  void initializePermanentOverlays(List<OverlayPage> permanentOverlays) {
    _overlays.clear();
    _overlays.addAll(permanentOverlays);
    
    // Sort by priority
    _overlays.sort((a, b) => a.priority.compareTo(b.priority));
    
    // Activate first overlay if available
    if (_overlays.isNotEmpty) {
      _activeIndex = 0;
      _overlays[0].onActivate();
      _overlays[0].onOpen();
    }
    
    notifyListeners();
  }
}