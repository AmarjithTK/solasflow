import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';

/// Lumen secondary/outline button.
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
    return ShadcnSecondaryButtonAdapter(
      label: label,
      icon: icon,
      onPressed: onPressed,
      compact: compact,
    );
  }
}

class ShadcnSecondaryButtonAdapter extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool compact;

  const ShadcnSecondaryButtonAdapter({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.compact,
  });

  @override
  State<ShadcnSecondaryButtonAdapter> createState() =>
      _ShadcnSecondaryButtonAdapterState();
}

class _ShadcnSecondaryButtonAdapterState
    extends State<ShadcnSecondaryButtonAdapter> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final height = widget.compact ? 44.0 : 52.0;
    final bg = !enabled
        ? AppColors.beige
        : _pressed
        ? AppColors.beigeDeep
        : _hovered
        ? AppColors.beige
        : AppColors.warmWhite;
    final fg = enabled ? AppColors.ink : AppColors.inkMuted;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) {
          if (mounted) setState(() => _focused = v);
        },
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (enabled) widget.onPressed!();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) {
            if (enabled && mounted) setState(() => _hovered = true);
          },
          onExit: (_) {
            if (mounted) {
              setState(() {
                _hovered = false;
                _pressed = false;
              });
            }
          },
          child: Listener(
            onPointerDown: enabled
                ? (_) => setState(() => _pressed = true)
                : null,
            onPointerUp: enabled ? (_) => setState(() => _pressed = false) : null,
            onPointerCancel: enabled
                ? (_) => setState(() => _pressed = false)
                : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: enabled ? widget.onPressed : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                width: double.infinity,
                height: height,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: _focused
                      ? [
                          BoxShadow(
                            color: AppColors.brand.withValues(alpha: 0.3),
                            blurRadius: 0,
                            spreadRadius: 3,
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        size: 17,
                        color: enabled ? AppColors.brand : AppColors.inkMuted,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          color: fg,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

