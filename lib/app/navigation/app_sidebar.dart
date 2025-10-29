import 'package:flutter/material.dart';
import 'package:app/app/navigation/tab_container.dart';
import 'package:app/core/theme/app_theme_extensions.dart';

class AppSidebar extends StatelessWidget {
  final List<AppTab> tabs;
  final int activeIndex;
  final Function(int) onTabSelected;
  final Function(int) onTabClosed;
  final bool isCollapsed;
  final VoidCallback onToggleCollapse;

  const AppSidebar({
    super.key,
    required this.tabs,
    required this.activeIndex,
    required this.onTabSelected,
    required this.onTabClosed,
    required this.isCollapsed,
    required this.onToggleCollapse,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: context.durations.fast,
      width: isCollapsed ? context.sizes.sidebarCollapsedWidth : context.sizes.sidebarExpandedWidth,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.alpha.a05),
            blurRadius: 8,
            offset: const Offset(2, 0),
          ),
        ],
        border: Border(
          right: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: context.alpha.a20),
            width: 1,
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showExpanded = constraints.maxWidth > 150;
          return Column(
            children: [
              _buildHeader(context, showExpanded),
              _buildNavigationTabs(context, showExpanded),
              Container(
                height: 1,
                margin: EdgeInsets.symmetric(horizontal: context.spacing.s),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Theme.of(context).dividerColor.withValues(alpha: context.alpha.a30),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              _buildOpenTabs(context, showExpanded),
              _buildCollapseButton(context, showExpanded),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool showExpanded) {
    return Container(
      height: context.sizes.headerHeight,
      padding: EdgeInsets.all(context.spacing.xs),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primaryContainer.withValues(alpha: context.alpha.a30),
            Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a20),
          ],
        ),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: context.alpha.a30),
            width: 1,
          ),
        ),
      ),
      child: ClipRect(
        child: !showExpanded 
            ? Center(
                child: Icon(
                  Icons.edit_document,
                  size: context.sizes.iconL + 4,
                  color: Theme.of(context).colorScheme.primary,
                ),
              )
            : Row(
                children: [
                  Container(
                    width: context.sizes.iconL + 4,
                    height: context.sizes.iconL + 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: context.alpha.a10),
                      borderRadius: BorderRadius.circular(context.radius.s),
                    ),
                    child: Icon(
                      Icons.edit_document,
                      size: context.sizes.iconXs,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  SizedBox(width: context.spacing.xs),
                  Expanded(
                    child: Text(
                      'MarScholr',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildNavigationTabs(BuildContext context, bool showExpanded) {
    final permanentTabs = tabs.where((tab) => 
      tab.type == TabType.projects || 
      tab.type == TabType.chatMenu ||
      tab.type == TabType.settings
    ).toList();

    return Container(
      padding: EdgeInsets.symmetric(vertical: context.spacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...permanentTabs.map((tab) {
            final originalIndex = tabs.indexOf(tab);
            return _buildSidebarTab(context, tab, originalIndex, isPermanent: true, showExpanded: showExpanded);
          }),
        ],
      ),
    );
  }

  Widget _buildOpenTabs(BuildContext context, bool showExpanded) {
    final openTabs = tabs.where((tab) => 
      tab.type == TabType.chat || tab.type == TabType.project
    ).toList();

    if (openTabs.isEmpty) {
      return Expanded(
        child: !showExpanded 
            ? const SizedBox.shrink()
            : Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.tab,
                      size: 48,
                     color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a30),
                    ),
                    SizedBox(height: context.spacing.s),
                    Text(
                      'No open tabs',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a50),
                      ),
                    ),
                    SizedBox(height: context.spacing.xxs),
                    Text(
                      'Open a project or start a chat',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a40),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
      );
    }

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showExpanded) ...[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.spacing.m, vertical: context.spacing.xs),
              child: Row(
                children: [
                  Text(
                    'Open Files',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a60),
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(width: context.spacing.xs),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: context.alpha.a10),
                      borderRadius: BorderRadius.circular(context.radius.m),
                    ),
                    child: Text(
                      '${openTabs.length}',
                      style: Theme.of(context).textTheme.labelSmall
                      // style: TextStyle(
                      //   // fontSize: 10,
                      //   // fontSize: Theme.of(context).textTheme.labelSmall,
                      //   fontWeight: FontWeight.w600,
                      //   color: Theme.of(context).colorScheme.primary,
                      // ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: openTabs.length,
              itemBuilder: (context, index) {
                final tab = openTabs[index];
                final originalIndex = tabs.indexOf(tab);
                return _buildSidebarTab(context, tab, originalIndex, isPermanent: false, showExpanded: showExpanded);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarTab(BuildContext context, AppTab tab, int index, {required bool isPermanent, required bool showExpanded}) {
    final isActive = index == activeIndex && tab.type != TabType.settings;
    
    return Container(
      margin: EdgeInsets.symmetric(horizontal: context.spacing.xs, vertical: 1),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onTabSelected(index),
          borderRadius: BorderRadius.circular(context.radius.xl),
          hoverColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a50),
          child: Container(
            height: isPermanent ? 48 : 40,
            padding: EdgeInsets.symmetric(vertical: context.spacing.xs),
            decoration: BoxDecoration(
              color: isActive 
                  ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: context.alpha.a40)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(context.radius.xl),
              border: isActive
                  ? Border.all(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: context.alpha.a40),
                      width: 1.5,
                    )
                  : null,
            ),
            child: !showExpanded 
                ? Tooltip(
                    message: tab.title,
                    child: Center(
                      child: Icon(
                        tab.icon,
                        size: context.sizes.iconXl,
                        color: isActive
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                      ),
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.symmetric(horizontal: context.spacing.s),
                    child: Row(
                      children: [
                        Icon(
                          tab.icon,
                          size: isPermanent ? context.sizes.iconL : context.sizes.iconM,
                          color: isActive
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                        ),
                        SizedBox(width: context.spacing.s),
                        Expanded(
                          child: Text(
                            tab.title,
                            style: TextStyle(
                              fontSize: isPermanent ? 14 : 13,
                              fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                              color: isActive
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a80),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (tab.removable) ...[
                          SizedBox(width: context.spacing.xxs),
                          InkWell(
                            onTap: () => onTabClosed(index),
                            borderRadius: BorderRadius.circular(context.radius.s),
                            child: Icon(
                              Icons.close,
                              size: context.sizes.iconS,
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a60),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollapseButton(BuildContext context, bool showExpanded) {
    return Container(
      padding: EdgeInsets.all(context.spacing.s),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: context.alpha.a30),
            width: 1,
          ),
        ),
      ),
      child: Tooltip(
        message: isCollapsed ? 'Expand sidebar' : 'Collapse sidebar',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onToggleCollapse,
            borderRadius: BorderRadius.circular(context.radius.l),
            child: Container(
              height: context.sizes.controlHeight,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a40),
                borderRadius: BorderRadius.circular(context.radius.l),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline.withValues(alpha: context.alpha.a20),
                  width: 1,
                ),
              ),
              child: !showExpanded
                  ? Center(
                      child: Icon(
                        Icons.chevron_right,
                        size: context.sizes.iconM,
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                      ),
                    )
                  : Padding(
                      padding: EdgeInsets.symmetric(horizontal: context.spacing.s),
                      child: Row(
                        children: [
                          Icon(
                            Icons.view_sidebar,
                            size: context.sizes.iconS,
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                          ),
                          SizedBox(width: context.spacing.xs),
                          Expanded(
                            child: Text(
                              'Sidebar',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_left,
                            size: context.sizes.iconM,
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
