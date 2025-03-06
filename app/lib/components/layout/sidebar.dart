import 'package:flutter/material.dart';
import '../features/file_tree.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class Sidebar extends StatefulWidget {
  final double width;

  const Sidebar({
    super.key,
    this.width = 250,
  });

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  bool isFileTreeExpanded = true;
  bool isOutlineExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      color: const Color(0xFF2A2E34),
      child: Column(
        children: [
          _buildSectionHeader(
            title: 'Files',
            isExpanded: isFileTreeExpanded,
            onToggle: () {
              setState(() {
                isFileTreeExpanded = !isFileTreeExpanded;
              });
            },
          ),
          if (isFileTreeExpanded)
            Expanded(
              flex: 3,
              child: FileTree(),
            ),
          _buildSectionHeader(
            title: 'Outline',
            isExpanded: isOutlineExpanded,
            onToggle: () {
              setState(() {
                isOutlineExpanded = !isOutlineExpanded;
              });
            },
          ),
          if (isOutlineExpanded)
            Expanded(
              flex: 2,
              child: _buildOutlinePanel(),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required bool isExpanded,
    required VoidCallback onToggle,
  }) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: const Color(0xFF1E1E1E),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          IconButton(
            icon: Icon(
              isExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
              color: Colors.white,
              size: 18,
            ),
            onPressed: onToggle,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildOutlinePanel() {
    // This would be populated with actual document outline
    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        _buildOutlineItem('Introduction', 1),
        _buildOutlineItem('Background', 1),
        _buildOutlineItem('Literature Review', 1),
        _buildOutlineItem('Previous Work', 2),
        _buildOutlineItem('Current Approaches', 2),
        _buildOutlineItem('Methodology', 1),
        _buildOutlineItem('Experimental Setup', 2),
        _buildOutlineItem('Results', 1),
        _buildOutlineItem('Discussion', 1),
        _buildOutlineItem('Conclusion', 1),
        _buildOutlineItem('References', 1),
      ],
    );
  }

  Widget _buildOutlineItem(String title, int level) {
    return Padding(
      padding: EdgeInsets.only(left: (level - 1) * 16.0, top: 4, bottom: 4),
      child: Row(
        children: [
          Icon(
            FontAwesomeIcons.fileLines,
            size: 14,
            color: const Color(0xFF808080),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
} 