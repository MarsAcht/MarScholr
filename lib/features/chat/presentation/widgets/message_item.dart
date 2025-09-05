import 'package:flutter/material.dart';
import 'package:app/core/theme/app_theme_extensions.dart';
import 'package:app/features/chat/domain/models/chat_message.dart';

class MessageItem extends StatefulWidget {
  final ChatMessage message;
  final bool isEditing;
  final VoidCallback onStartEdit;
  final VoidCallback onCancelEdit;
  final void Function(String newText) onSaveEdit;

  const MessageItem({
    super.key,
    required this.message,
    required this.isEditing,
    required this.onStartEdit,
    required this.onCancelEdit,
    required this.onSaveEdit,
  });

  @override
  State<MessageItem> createState() => _MessageItemState();
}

class _MessageItemState extends State<MessageItem> {
  TextEditingController? _controller;

  @override
  void didUpdateWidget(covariant MessageItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isEditing &&
        (oldWidget.message.id != widget.message.id || _controller == null)) {
      _controller?.dispose();
      _controller = TextEditingController(text: widget.message.text);
    }
    if (!widget.isEditing && _controller != null) {
      _controller?.dispose();
      _controller = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: context.spacing.s,
        horizontal: context.spacing.l,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectableText.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: message.isUser ? 'User' : 'Agent',
                  style:
                      Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface
                            .withValues(alpha: context.alpha.a70),
                      ) ??
                      TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface
                            .withValues(alpha: context.alpha.a70),
                      ),
                ),
                const TextSpan(text: '\n'),
                TextSpan(
                  text: message.text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (message.isUser) ...[
            SizedBox(height: context.spacing.xs),
            if (widget.isEditing)
              _buildInlineEditor(context)
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: widget.onStartEdit,
                  icon: Icon(Icons.edit, size: context.sizes.iconXs),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.spacing.xs,
                      vertical: context.spacing.xxs,
                    ),
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildInlineEditor(BuildContext context) {
    _controller ??= TextEditingController(text: widget.message.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          minLines: 1,
          maxLines: 6,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: context.spacing.s,
              vertical: context.spacing.xs,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.radius.l),
            ),
          ),
        ),
        SizedBox(height: context.spacing.xs),
        Row(
          children: [
            ElevatedButton(
              onPressed: () => widget.onSaveEdit(_controller!.text),
              child: const Text('Save & Regenerate'),
            ),
            SizedBox(width: context.spacing.xs),
            TextButton(
              onPressed: widget.onCancelEdit,
              child: const Text('Cancel'),
            ),
          ],
        ),
      ],
    );
  }
}
