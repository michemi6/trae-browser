import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// The address / search field in the app bar.
///
/// Keeps its own [TextEditingController] and re-syncs from the active tab
/// whenever the tab's URL changes, unless the user is actively editing.
class UrlBar extends StatefulWidget {
  const UrlBar({
    super.key,
    required this.url,
    required this.onSubmitted,
  });

  /// Current URL of the active tab (empty for a fresh tab).
  final String url;

  /// Called with the raw user input when the field is submitted.
  final ValueChanged<String> onSubmitted;

  @override
  State<UrlBar> createState() => _UrlBarState();
}

class _UrlBarState extends State<UrlBar> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.url);
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // Rebuild so the clear button toggles as the text changes.
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() => setState(() {});

  @override
  void didUpdateWidget(covariant UrlBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.url != oldWidget.url && !_focusNode.hasFocus) {
      _controller.text = widget.url;
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onTextChanged)
      ..dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSecure = widget.url.startsWith('https://');

    return Container(
      height: 40,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(
            widget.url.isEmpty
                ? Icons.search
                : (isSecure ? Icons.lock_outline : Icons.public),
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              textInputAction: TextInputAction.go,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: (value) {
                _focusNode.unfocus();
                widget.onSubmitted(value);
              },
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: AppLocalizations.of(context).searchOrEnterUrl,
              ),
              style: theme.textTheme.bodyMedium,
            ),
          ),
          if (_controller.text.isNotEmpty)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 18),
              onPressed: () {
                _controller.clear();
                _focusNode.requestFocus();
              },
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}
