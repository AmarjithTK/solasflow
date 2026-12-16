import 'package:flutter/material.dart';

/// shadcn/ui-style Switch: 36×20 track, 16×16 thumb, white when checked.
class ShadcnSwitch extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return Semantics(
      button: true,
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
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
                color: !enabled
                    ? const Color(0xFF18181B)
                    : value
                    ? const Color(0xFFFAFAFA)
                    : const Color(0xFF27272A),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: value
                      ? Colors.transparent
                      : const Color(0xFF3F3F46),
                  width: 1,
                ),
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
                    color: !enabled
                        ? const Color(0xFF71717A)
                        : value
                        ? const Color(0xFF09090B)
                        : const Color(0xFFFAFAFA),
                    shape: BoxShape.circle,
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
