import 'package:flutter/material.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final compact = MediaQuery.of(context).size.width < 560;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.headlineSmall),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: theme.textTheme.bodySmall),
        ],
      ],
    );

    if (compact && trailing != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            titleBlock,
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: trailing!,
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 14),
      child: Row(
        children: [
          Expanded(child: titleBlock),
          if (trailing != null) ...[
            const SizedBox(width: 16),
            Flexible(
              flex: 0,
              child: trailing!,
            ),
          ],
        ],
      ),
    );
  }
}
