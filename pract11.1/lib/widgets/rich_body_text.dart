import 'package:flutter/material.dart';

class RichBodyText extends StatelessWidget {
  final String text;

  const RichBodyText({super.key, required this.text});

  List<InlineSpan> _parseInlineSpans(
    String line,
    TextStyle baseStyle,
    ColorScheme colorScheme,
  ) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'(\*\*(.+?)\*\*|\*(.+?)\*|`(.+?)`)');
    var lastIndex = 0;

    for (final match in pattern.allMatches(line)) {
      if (match.start > lastIndex) {
        spans.add(
          TextSpan(
            text: line.substring(lastIndex, match.start),
            style: baseStyle,
          ),
        );
      }

      if (match.group(2) != null) {
        spans.add(
          TextSpan(
            text: match.group(2),
            style: baseStyle.copyWith(fontWeight: FontWeight.bold),
          ),
        );
      } else if (match.group(3) != null) {
        spans.add(
          TextSpan(
            text: match.group(3),
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      } else if (match.group(4) != null) {
        spans.add(
          TextSpan(
            text: ' ${match.group(4)} ',
            style: baseStyle.copyWith(
              fontFamily: 'monospace',
              backgroundColor: colorScheme.surfaceContainerHighest,
              color: colorScheme.primary,
            ),
          ),
        );
      }

      lastIndex = match.end;
    }

    if (lastIndex < line.length) {
      spans.add(
        TextSpan(
          text: line.substring(lastIndex),
          style: baseStyle,
        ),
      );
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final baseStyle = Theme.of(context).textTheme.bodyLarge ??
        const TextStyle(fontSize: 16);
    final lines = text.split('\n');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines.length; i++) ...[
          _buildLine(context, lines[i], baseStyle, colorScheme),
          if (i < lines.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildLine(
    BuildContext context,
    String rawLine,
    TextStyle baseStyle,
    ColorScheme colorScheme,
  ) {
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty) {
      return const SizedBox(height: 4);
    }

    if (trimmed.startsWith('# ')) {
      return Text(
        trimmed.substring(2),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
            ),
      );
    }

    if (trimmed.startsWith('- ')) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 8),
            child: Text(
              '-',
              style: baseStyle.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: _parseInlineSpans(
                  trimmed.substring(2),
                  baseStyle,
                  colorScheme,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Text.rich(
      TextSpan(
        children: _parseInlineSpans(trimmed, baseStyle, colorScheme),
      ),
    );
  }
}