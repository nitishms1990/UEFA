import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class GlowButton extends StatelessWidget {
  const GlowButton({
    super.key,
    required this.label,
    required this.style,
    required this.glowColor,
    required this.onPressed,
  });

  final String label;
  final ButtonStyle style;
  final Color glowColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: AppTheme.glow(glowColor),
        borderRadius: BorderRadius.circular(32),
      ),
      child: ElevatedButton(
        style: style,
        onPressed: onPressed,
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          softWrap: true,
        ),
      ),
    );
  }
}
