import 'package:flutter/material.dart';

/// Simple centered empty-state placeholder used by the list screens.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: theme.disabledColor),
          const SizedBox(height: 12),
          Text(message, style: TextStyle(color: theme.hintColor)),
        ],
      ),
    );
  }
}
