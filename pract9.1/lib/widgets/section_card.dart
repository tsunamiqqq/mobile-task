import 'package:flutter/material.dart';

class SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  final bool isCompact;

  const SectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final padding = isCompact ? 12.0 : 16.0;
    final spacing = isCompact ? 8.0 : 14.0;

    return Card(
      margin: EdgeInsets.only(bottom: isCompact ? 10 : 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const Divider(),
            SizedBox(height: spacing / 2),
            ...children.expand((widget) => [widget, SizedBox(height: spacing)]),
          ]..removeLast(),
        ),
      ),
    );
  }
}