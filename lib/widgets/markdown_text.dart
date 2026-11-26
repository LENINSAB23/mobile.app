import 'package:flutter/material.dart';

/// Muestra el Markdown básico que devuelve Gemini (negrita, títulos, listas y
/// separadores) sin depender de paquetes externos.
class MarkdownText extends StatelessWidget {
  final String data;
  final TextStyle style;

  const MarkdownText(this.data, {super.key, required this.style});

  static final _heading = RegExp(r'^(#{1,6})\s+(.*)$');
  static final _bullet = RegExp(r'^\s*[*\-•]\s+(.*)$');
  static final _numbered = RegExp(r'^\s*(\d+)[.)]\s+(.*)$');
  static final _divider = RegExp(r'^\s*(-{3,}|\*{3,}|_{3,})\s*$');
  static final _bold = RegExp(r'\*\*(.+?)\*\*|__(.+?)__');

  @override
  Widget build(BuildContext context) {
    final blocks = <Widget>[];
    final lines = data.replaceAll('\r\n', '\n').split('\n');

    for (final raw in lines) {
      final line = raw.trimRight();

      if (line.trim().isEmpty) {
        blocks.add(const SizedBox(height: 6));
        continue;
      }

      if (_divider.hasMatch(line)) {
        blocks.add(Divider(height: 14, color: style.color?.withValues(alpha: 0.2)));
        continue;
      }

      final heading = _heading.firstMatch(line);
      if (heading != null) {
        final level = heading.group(1)!.length;
        blocks.add(Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 2),
          child: _richText(
            heading.group(2)!,
            style.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: (style.fontSize ?? 14) + (level <= 2 ? 3 : 1),
            ),
          ),
        ));
        continue;
      }

      final bullet = _bullet.firstMatch(line);
      if (bullet != null) {
        blocks.add(_listItem('•', bullet.group(1)!));
        continue;
      }

      final numbered = _numbered.firstMatch(line);
      if (numbered != null) {
        blocks.add(_listItem('${numbered.group(1)}.', numbered.group(2)!));
        continue;
      }

      blocks.add(_richText(line, style));
    }

    // Quita espacios sobrantes al inicio y al final del mensaje
    while (blocks.isNotEmpty && blocks.first is SizedBox) {
      blocks.removeAt(0);
    }
    while (blocks.isNotEmpty && blocks.last is SizedBox) {
      blocks.removeLast();
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: blocks);
  }

  Widget _listItem(String marker, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 1, bottom: 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: marker.length > 1 ? 22 : 14,
            child: Text(marker, style: style.copyWith(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: _richText(text, style)),
        ],
      ),
    );
  }

  /// Convierte **texto** en negrita dentro de una línea.
  Widget _richText(String text, TextStyle baseStyle) {
    final spans = <TextSpan>[];
    var start = 0;
    for (final match in _bold.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start)));
      }
      spans.add(TextSpan(
        text: match.group(1) ?? match.group(2),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ));
      start = match.end;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start)));
    }
    return SelectableText.rich(TextSpan(style: baseStyle, children: spans));
  }
}
