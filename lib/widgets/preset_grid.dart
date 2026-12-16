import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import 'section_header.dart';

/// Unified preset duration grid — single flat list, no primary/secondary split.
///
/// Uses a grid layout where every row has the same number of equally-wide
/// columns so the section always looks uniform.
class PresetGrid extends StatelessWidget {
  final List<int> presets;
  final int? selectedValue;
  final int? armedValue;
  final ValueChanged<int> onTap;
  final bool showCustomButton;
  final VoidCallback? onCustomTap;

  const PresetGrid({
    super.key,
    required this.presets,
    this.selectedValue,
    this.armedValue,
    required this.onTap,
    this.showCustomButton = true,
    this.onCustomTap,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final colors = brightness == Brightness.light
        ? AppColors.light
        : AppColors.dark;

    // Total items including optional Custom button
    final itemCount = presets.length + (showCustomButton ? 1 : 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SectionHeader(
          label: AppLocalizations.of(context)!.presetGridQuickPresets,
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            // Minimum chip width to keep labels readable
            const double minChipWidth = 64;
            const double spacing = 8;

            // Max columns that fit, at least 2
            int columns =
                ((constraints.maxWidth + spacing) / (minChipWidth + spacing))
                    .floor();
            if (columns < 2) columns = 2;

            final rows = (itemCount / columns).ceil();

            return Column(
              children: List.generate(rows, (rowIndex) {
                final start = rowIndex * columns;
                final end = (start + columns).clamp(0, itemCount);
                final rowItems = <Widget>[];

                for (int i = start; i < end; i++) {
                  if (i < presets.length) {
                    rowItems.add(
                      Expanded(
                        child: Padding(
                          padding:
                              const EdgeInsetsDirectional.only(end: spacing),
                          child: _PresetChip(
                            label: _formatLabel(presets[i]),
                            selected: presets[i] == selectedValue,
                            armed: presets[i] == armedValue,
                            colors: colors,
                            onTap: () => onTap(presets[i]),
                          ),
                        ),
                      ),
                    );
                  } else if (showCustomButton && i == presets.length) {
                    rowItems.add(
                      Expanded(
                        child: Padding(
                          padding:
                              const EdgeInsetsDirectional.only(end: spacing),
                          child: _PresetChip(
                            label: '',
                            selected: false,
                            armed: false,
                            colors: colors,
                            onTap: onCustomTap ?? () {},
                            iconOnly: true,
                          ),
                        ),
                      ),
                    );
                  }
                }

                // Pad incomplete rows to maintain grid alignment
                while (rowItems.length < columns) {
                  rowItems.add(const Expanded(child: SizedBox()));
                }

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: rowIndex < rows - 1 ? spacing : 0,
                  ),
                  child: Row(children: rowItems),
                );
              }),
            );
          },
        ),
      ],
    );
  }

  String _formatLabel(int minutes) {
    if (minutes >= 60) {
      final h = minutes ~/ 60;
      final m = minutes % 60;
      return m == 0 ? '${h}h' : '${h}h ${m}m';
    }
    return '${minutes}m';
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool armed;
  final ColorTokens colors;
  final VoidCallback onTap;
  final bool iconOnly;

  const _PresetChip({
    required this.label,
    required this.selected,
    required this.armed,
    required this.colors,
    required this.onTap,
    this.iconOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color borderColor;
    Color textColor;

    if (armed) {
      bgColor = colors.surfaceSubtle;
      borderColor = colors.accentBorder;
      textColor = colors.textPrimary;
    } else if (selected) {
      bgColor = colors.primaryAction;
      borderColor = colors.primaryAction;
      textColor = colors.primaryActionOn;
    } else {
      bgColor = Colors.transparent;
      borderColor = colors.chipBorder;
      textColor = colors.textPrimary;
    }

    final semanticLabel = iconOnly
        ? AppLocalizations.of(context)!.timerPanelCustomTimer
        : label;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Tooltip(
        message: semanticLabel,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                height: 36,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: borderColor, width: 1),
                ),
            child: iconOnly
                ? Center(
                    child: Icon(Icons.edit_rounded, size: 15, color: textColor),
                  )
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: GoogleFonts.inter(
                            color: textColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0,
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
