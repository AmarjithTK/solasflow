import 'package:flutter/material.dart';

import 'shadcn_primitives.dart';

/// Primary action button — shadcn default Button (solid black on white).
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool compact;

  const PrimaryButton({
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
      variant: ShadcnButtonVariant.primary,
    );
  }
}
