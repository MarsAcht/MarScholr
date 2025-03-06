import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_state.dart';

class FileTree extends StatefulWidget {
  const FileTree({super.key});

  @override
  State<FileTree> createState() => _FileTreeState();
}

class _FileTreeState extends State<FileTree> {
  final List<FileItem> _files = [
    FileItem(
      name: 'main.tex',
      type: FileType.tex,
      isExpanded: false,
      children: [],
      content: '\\documentclass{article}\n\\usepackage{graphicx}\n\\usepackage{amsmath}\n\\usepackage{hyperref}\n\\usepackage{cite}\n\n\\title{LaTeX Editor Demo}\n\\author{Flutter App}\n\\date{\\today}\n\n\\begin{document}\n\n\\maketitle\n\\tableofcontents\n\n\\section{Introduction}\n\\input{chapters/introduction}\n\n\\section{Background}\n\\input{chapters/background}\n\n\\section{Methodology}\n\\input{chapters/methodology}\n\n\\section{Conclusion}\nThis is the conclusion of our paper.\n\n\\bibliographystyle{plain}\n\\bibliography{references}\n\n\\end{document}',
    ),
    FileItem(
      name: 'chapters',
      type: FileType.folder,
      isExpanded: true,
      children: [
        FileItem(
          name: 'introduction.tex',
          type: FileType.tex,
          isExpanded: false,
          children: [],
          content: 'This is the introduction chapter of our document.\n\nLaTeX is a high-quality typesetting system; it includes features designed for the production of technical and scientific documentation.\n\nLaTeX is the de facto standard for the communication and publication of scientific documents. LaTeX is available as free software.\n\nYou can use inline math like \$E=mc^2\$ or display equations:\n\n\\begin{equation}\n\\int_{a}^{b} f(x) \\, dx = F(b) - F(a)\n\\end{equation}',
        ),
        FileItem(
          name: 'background.tex',
          type: FileType.tex,
          isExpanded: false,
          children: [],
          content: 'This chapter provides background information on the topic.\n\n\\subsection{History}\nThe history of this field dates back to the early 20th century when researchers first began to explore these concepts.\n\n\\subsection{Related Work}\nNumerous studies have been conducted in this area. Some notable examples include:\n\n\\begin{itemize}\n  \\item Smith et al. (2018) proposed a novel approach to solving this problem.\n  \\item Jones and Johnson (2020) extended this work with additional optimizations.\n  \\item The comprehensive survey by Williams (2021) provides an excellent overview.\n\\end{itemize}\n\nWe can represent this information in a table:\n\n\\begin{table}[h]\n  \\centering\n  \\begin{tabular}{|l|c|r|}\n    \\hline\n    Author & Year & Impact Factor \\\\\n    \\hline\n    Smith et al. & 2018 & 4.2 \\\\\n    Jones and Johnson & 2020 & 3.8 \\\\\n    Williams & 2021 & 5.1 \\\\\n    \\hline\n  \\end{tabular}\n  \\caption{Summary of related work}\n  \\label{tab:related_work}\n\\end{table}',
        ),
        FileItem(
          name: 'methodology.tex',
          type: FileType.tex,
          isExpanded: false,
          children: [],
          content: 'This chapter describes our methodology in detail.\n\n\\subsection{Experimental Setup}\nOur experiments were conducted using the following setup:\n\n\\begin{align}\n\\mathbf{X} &= \\begin{bmatrix}\n  x_{11} & x_{12} & \\ldots & x_{1n} \\\\\n  x_{21} & x_{22} & \\ldots & x_{2n} \\\\\n  \\vdots & \\vdots & \\ddots & \\vdots \\\\\n  x_{m1} & x_{m2} & \\ldots & x_{mn}\n\\end{bmatrix} \\\\[1em]\nf(x) &= \\frac{1}{\\sqrt{2\\pi\\sigma^2}} e^{-\\frac{(x-\\mu)^2}{2\\sigma^2}}\n\\end{align}\n\n\\subsection{Algorithm}\nOur proposed algorithm can be described as follows:\n\n\\begin{algorithm}\n\\caption{Gradient Descent}\n\\begin{algorithmic}[1]\n  \\PROCEDURE{GradientDescent}{f, \\nabla f, x_0, \\alpha, \\epsilon, N_{max}}\n    \\STATE k \\gets 0\n    \\WHILE{k < N_{max} \\AND \\|\\nabla f(x_k)\\| > \\epsilon}\n      \\STATE x_{k+1} \\gets x_k - \\alpha \\nabla f(x_k)\n      \\STATE k \\gets k + 1\n    \\ENDWHILE\n    \\RETURN x_k\n  \\ENDPROCEDURE\n\\end{algorithmic}\n\\end{algorithm}\n\nWe include a reference to Figure \\ref{fig:results} which shows our results.',
        ),
      ],
    ),
    FileItem(
      name: 'figures',
      type: FileType.folder,
      isExpanded: false,
      children: [
        FileItem(
          name: 'diagram.png',
          type: FileType.image,
          isExpanded: false,
          children: [],
        ),
        FileItem(
          name: 'results.png',
          type: FileType.image,
          isExpanded: false,
          children: [],
        ),
      ],
    ),
    FileItem(
      name: 'references.bib',
      type: FileType.bib,
      isExpanded: false,
      children: [],
      content: '@article{smith2018,\n  author  = {Smith, John and Doe, Jane and Brown, Robert},\n  title   = {A Novel Approach to Problem Solving},\n  journal = {Journal of Scientific Research},\n  year    = {2018},\n  volume  = {42},\n  number  = {3},\n  pages   = {123--145}\n}\n\n@article{jones2020,\n  author  = {Jones, Michael and Johnson, Sarah},\n  title   = {Optimizations for Problem Solving Algorithms},\n  journal = {Computational Science},\n  year    = {2020},\n  volume  = {15},\n  number  = {2},\n  pages   = {78--92}\n}\n\n@book{williams2021,\n  author    = {Williams, Emma},\n  title     = {Comprehensive Survey of Modern Techniques},\n  publisher = {Academic Press},\n  year      = {2021},\n  address   = {New York},\n  isbn      = {978-3-16-148410-0}\n}',
    ),
  ];

  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildSearchBar(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: _files.length,
            itemBuilder: (context, index) {
              return _buildFileItem(_files[index], 0);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: TextField(
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search files...',
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
          prefixIcon: Icon(Icons.search, color: Colors.white.withValues(alpha: 0.7)),
          filled: true,
          fillColor: const Color(0xFF1E1E1E),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildFileItem(FileItem item, int level) {
    // Skip items that don't match search query if search is active
    if (_searchQuery.isNotEmpty &&
        !item.name.toLowerCase().contains(_searchQuery.toLowerCase()) &&
        item.children.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            if (item.type == FileType.folder) {
              setState(() {
                item.isExpanded = !item.isExpanded;
              });
            } else {
              // Handle file selection
              final appState = Provider.of<AppState>(context, listen: false);
              final newEditor = appState.editor.copyWith(
                currentFile: item.name,
                // Use the file's content property
                content: item.content.isNotEmpty ? item.content : 'Content of ${item.name}',
              );
              appState.updateEditor(newEditor);
            }
          },
          child: Padding(
            padding: EdgeInsets.only(
              left: level * 16.0,
              top: 4,
              bottom: 4,
              right: 8,
            ),
            child: Row(
              children: [
                _getIconForFileType(item.type, item.isExpanded),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (item.type != FileType.folder)
                  IconButton(
                    icon: const Icon(
                      Icons.more_vert,
                      color: Colors.white,
                      size: 16,
                    ),
                    onPressed: () {
                      // Show file options menu
                    },
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
              ],
            ),
          ),
        ),
        if (item.isExpanded && item.children.isNotEmpty)
          ...item.children.map((child) => _buildFileItem(child, level + 1)),
      ],
    );
  }

  Widget _getIconForFileType(FileType type, bool isExpanded) {
    switch (type) {
      case FileType.folder:
        return Icon(
          isExpanded ? Icons.folder_open : Icons.folder,
          color: const Color(0xFF4CAF50),
          size: 16,
        );
      case FileType.tex:
        return const Icon(
          Icons.description,
          color: Colors.blue,
          size: 16,
        );
      case FileType.bib:
        return const Icon(
          Icons.book,
          color: Colors.orange,
          size: 16,
        );
      case FileType.image:
        return const Icon(
          Icons.image,
          color: Colors.purple,
          size: 16,
        );
      default:
        return const Icon(
          Icons.insert_drive_file,
          color: Colors.grey,
          size: 16,
        );
    }
  }
}

enum FileType {
  folder,
  tex,
  bib,
  image,
  other,
}

class FileItem {
  final String name;
  final FileType type;
  bool isExpanded;
  final List<FileItem> children;
  final String content;

  FileItem({
    required this.name,
    required this.type,
    required this.isExpanded,
    required this.children,
    this.content = '',
  });
} 