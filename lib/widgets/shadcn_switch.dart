import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// shadcn/ui Switch (light): zinc track, white thumb, black when checked.
/// Supports hover, press, keyboard (Space/Enter), focus ring and click.
class ShadcnSwitch extends StatefulWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  const ShadcnSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  @override
  State<ShadcnSwitch> createState() => _ShadcnSwitchState();
}

class _ShadcnSwitchState extends State<ShadcnSwitch> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  void _toggle() {
    final cb = widget.onChanged;
    if (cb != null) cb(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final value = widget.value;

    final trackColor = !enabled
        ? const Color(0xFFE4E4E7).withValues(alpha: 0.55)
        : value
        ? (_pressed
              ? const Color(0xFF3F3F46)
              : _hovered
              ? const Color(0xFF27272A)
              : const Color(0xFF18181B))
        : (_pressed
              ? const Color(0xFFD4D4D8)
              : _hovered
              ? const Color(0xFFD4D4D8)
              : const Color(0xFFE4E4E7));
    final thumbColor = !enabled
        ? const Color(0xFFA1A1AA)
        : Colors.white;

    return Semantics(
      button: true,
      toggled: value,
      enabled: enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) {
          if (mounted) setState(() => _focused = v);
        },
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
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
              onTap: enabled ? _toggle : null,
              child: SizedBox(
                width: 44,
                height: 28,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    curve: Curves.easeOut,
                    width: 36,
                    height: 20,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: trackColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: value
                            ? Colors.transparent
                            : const Color(0xFFE4E4E7),
                        width: 1,
                      ),
                      boxShadow: _focused
                          ? [
                              BoxShadow(
                                color: const Color(0x3318181B),
                                blurRadius: 0,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: AnimatedAlign(
                      duration: const Duration(milliseconds: 120),
                      curve: Curves.easeOut,
                      alignment: value
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: thumbColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 2,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
