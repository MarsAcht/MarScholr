import 'package:flutter/material.dart';
import '../pages/tab_container.dart';

class VSCodeTabBar extends StatelessWidget {
  final List<AppTab> tabs;
  final int activeIndex;
  final Function(int) onTabSelected;
  final Function(int) onTabClosed;

  const VSCodeTabBar({
    super.key,
    required this.tabs,
    required this.activeIndex,
    required this.onTabSelected,
    required this.onTabClosed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(8), // 8px margin horizontally and vertically
      height: 35, // Thin like VSCode
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(12), // Rounded all corners
        border: Border.all(
          color: Theme.of(context).dividerColor,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          // Permanent tabs (home, projects, chatMenu)
          for (int i = 0; i < tabs.length; i++) ...[
            if (tabs[i].type == TabType.home || 
                tabs[i].type == TabType.projects || 
                tabs[i].type == TabType.chatMenu) ...[
              _buildTab(context, tabs[i], i),
              // Add thin dividers between permanent tabs
              if (i < tabs.length - 1 && 
                  (tabs[i + 1].type == TabType.projects || 
                   tabs[i + 1].type == TabType.chatMenu))
                Container(
                  width: 0.5,
                  height: 35,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
                ),
            ],
          ],
          
          // Divider between permanent and removable tabs
          if (tabs.any((tab) => tab.type == TabType.chat || tab.type == TabType.project))
            Container(
              width: 1,
              height: 20,
              color: Theme.of(context).dividerColor,
              margin: const EdgeInsets.symmetric(horizontal: 8),
            ),
          
          // Removable tabs (chat, project) - horizontally scrollable
          Expanded(
            child: _buildScrollableRemovableTabs(context),
          ),
          
          // Right side divider before settings
          Container(
            width: 1,
            height: 20,
            color: Theme.of(context).dividerColor,
            margin: const EdgeInsets.symmetric(horizontal: 8),
          ),
          
          // Settings tab (always on the right)
          for (int i = 0; i < tabs.length; i++) ...[
            if (tabs[i].type == TabType.settings)
              _buildTab(context, tabs[i], i),
          ],
        ],
      ),
    );
  }

  Widget _buildScrollableRemovableTabs(BuildContext context) {
    // Get only removable tabs with their original indices
    final List<MapEntry<int, AppTab>> removableTabs = [];
    for (int i = 0; i < tabs.length; i++) {
      if (tabs[i].type == TabType.chat || tabs[i].type == TabType.project) {
        removableTabs.add(MapEntry(i, tabs[i]));
      }
    }

    if (removableTabs.isEmpty) {
      return const SizedBox.shrink();
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: IntrinsicWidth(
        child: Row(
          children: [
            for (int i = 0; i < removableTabs.length; i++) ...[
              _buildTab(context, removableTabs[i].value, removableTabs[i].key),
              // Add thin dividers between removable tabs (except last one)
              if (i < removableTabs.length - 1)
                Container(
                  width: 0.5,
                  height: 35,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTab(BuildContext context, AppTab tab, int index) {
    // Settings tab should never be highlighted as active since it opens a dialog
    final isActive = index == activeIndex && tab.type != TabType.settings;
    
    return InkWell(
      onTap: () => onTabSelected(index),
      hoverColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(12), // Rounded all corners
      child: Container(
        constraints: const BoxConstraints(
          minWidth: 80,
          maxWidth: 200,
        ),
        height: 35,
        decoration: BoxDecoration(
          color: isActive 
              ? Theme.of(context).colorScheme.surface
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12), // Rounded all corners
          border: isActive
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 1.5,
                )
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Icon(
                tab.icon,
                size: 14,
                color: isActive
                    ? Theme.of(context).colorScheme.onSurface
                    : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              // Title
              Flexible(
                child: Text(
                  tab.title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w500 : FontWeight.normal,
                    color: isActive
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              // Close button (only for removable tabs)
              if (tab.removable) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: () => onTabClosed(index),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.close,
                      size: 12,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}