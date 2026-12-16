import 'package:flutter/material.dart';

import 'shadcn_primitives.dart';

/// Secondary/outline button — shadcn outline Button with hairline border.
class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool compact;

  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return ShadcnButton(
      label: label,
      icon: icon,
      onPressed: onPressed,
      expand: true,
      size: compact ? ShadcnButtonSize.sm : ShadcnButtonSize.md,
      variant: ShadcnButtonVariant.outline,
    );
  }
}
