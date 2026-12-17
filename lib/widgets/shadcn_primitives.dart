import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';
import '../theme/palette.dart' show AppColorAccess;

enum ShadcnButtonVariant { primary, secondary, outline, ghost, destructive }

enum ShadcnButtonSize { sm, md, lg, icon }

/// shadcn/ui Button: flat fill, no ripple, animated hover/pressed/focus
/// states, hairline border and 6px radius.
class ShadcnButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback? onPressed;
  final ShadcnButtonVariant variant;
  final ShadcnButtonSize size;
  final bool expand;
  final String? semanticLabel;

  const ShadcnButton({
    super.key,
    this.label = '',
    this.icon,
    this.trailingIcon,
    required this.onPressed,
    this.variant = ShadcnButtonVariant.primary,
    this.size = ShadcnButtonSize.md,
    this.expand = false,
    this.semanticLabel,
  });

  @override
  State<ShadcnButton> createState() => _ShadcnButtonState();
}

class _ShadcnButtonState extends State<ShadcnButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  double get _height => switch (widget.size) {
    ShadcnButtonSize.sm => 40,
    ShadcnButtonSize.md => 44,
    ShadcnButtonSize.lg => 48,
    ShadcnButtonSize.icon => 42,
  };

  EdgeInsets get _padding => switch (widget.size) {
    ShadcnButtonSize.sm => const EdgeInsets.symmetric(horizontal: 14),
    ShadcnButtonSize.md => const EdgeInsets.symmetric(horizontal: 18),
    ShadcnButtonSize.lg => const EdgeInsets.symmetric(horizontal: 22),
    ShadcnButtonSize.icon => EdgeInsets.zero,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final enabled = widget.onPressed != null;
    final ink = c.textPrimary;
    final paper = c.primaryActionOn;
    final muted = c.textMuted;

    late Color bg;
    late Color fg;
    late Color border;

    if (!enabled) {
      switch (widget.variant) {
        case ShadcnButtonVariant.primary:
          bg = c.surfaceSubtle;
          fg = muted;
          border = Colors.transparent;
        case ShadcnButtonVariant.secondary:
          bg = c.surfaceSubtle;
          fg = muted;
          border = Colors.transparent;
        case ShadcnButtonVariant.outline:
          bg = c.surface;
          fg = muted;
          border = c.surfaceBorder;
        case ShadcnButtonVariant.ghost:
          bg = Colors.transparent;
          fg = muted;
          border = Colors.transparent;
        case ShadcnButtonVariant.destructive:
          bg = c.surfaceSubtle;
          fg = muted;
          border = Colors.transparent;
      }
    } else {
      switch (widget.variant) {
        case ShadcnButtonVariant.primary:
          bg = _pressed
              ? AppColors.brandPressed
              : _hovered
              ? AppColors.brandHover
              : c.accent;
          fg = paper;
          border = Colors.transparent;
        case ShadcnButtonVariant.secondary:
          bg = _pressed
              ? c.surfaceStrong
              : _hovered
              ? c.surfaceBorder
              : c.surfaceSubtle;
          fg = ink;
          border = Colors.transparent;
        case ShadcnButtonVariant.outline:
          bg = _pressed
              ? c.surfaceBorder
              : _hovered
              ? c.surfaceSubtle
              : c.surface;
          fg = ink;
          border = c.surfaceBorder;
        case ShadcnButtonVariant.ghost:
          bg = _pressed
              ? c.surfaceBorder
              : _hovered
              ? c.surfaceSubtle
              : Colors.transparent;
          fg = ink;
          border = Colors.transparent;
        case ShadcnButtonVariant.destructive:
          bg = _pressed
              ? AppColors.brandPressed
              : _hovered
              ? c.destructive
              : c.destructive;
          fg = paper;
          border = Colors.transparent;
      }
    }

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 16, color: fg),
          if (widget.label.isNotEmpty) const SizedBox(width: 6),
        ],
        if (widget.label.isNotEmpty)
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.label,
                maxLines: 1,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  height: 1.2,
                  color: fg,
                ),
              ),
            ),
          ),
        if (widget.trailingIcon != null) ...[
          const SizedBox(width: 6),
          Icon(widget.trailingIcon, size: 15, color: fg),
        ],
      ],
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? (widget.label.isEmpty ? null : widget.label),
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
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                width: widget.size == ShadcnButtonSize.icon
                    ? 42
                    : widget.expand
                    ? double.infinity
                    : null,
                height: _height,
                padding: _padding,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border, width: 1),
                  boxShadow: [
                    if (enabled &&
                        widget.variant == ShadcnButtonVariant.primary)
                      BoxShadow(
                        color: c.accent.withValues(alpha: 0.2),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    if (_focused)
                      BoxShadow(
                        color: c.accent.withValues(alpha: 0.3),
                        blurRadius: 0,
                        spreadRadius: 3,
                      ),
                  ],
                ),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// shadcn/ui Toggle: outline square/column toggle with subtle accent when on.
class ShadcnToggle extends StatefulWidget {
  final bool active;
  final VoidCallback onTap;
  final Widget child;
  final String semanticLabel;

  const ShadcnToggle({
    super.key,
    required this.active,
    required this.onTap,
    required this.child,
    required this.semanticLabel,
  });

  @override
  State<ShadcnToggle> createState() => _ShadcnToggleState();
}

class _ShadcnToggleState extends State<ShadcnToggle> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ink = c.textPrimary;
    Color bg;
    Color border;
    if (widget.active) {
      bg = _pressed
          ? c.surfaceStrong
          : _hovered
          ? c.surfaceBorder
          : c.surfaceSubtle;
      border = c.surfaceStrong;
    } else {
      bg = _pressed
          ? c.surfaceBorder
          : _hovered
          ? c.surfaceSubtle
          : Colors.transparent;
      border = c.surfaceBorder;
    }

    return Semantics(
      button: true,
      toggled: widget.active,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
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
              widget.onTap();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) {
            if (mounted) setState(() => _hovered = true);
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
            onPointerDown: (_) => setState(() => _pressed = true),
            onPointerUp: (_) => setState(() => _pressed = false),
            onPointerCancel: (_) => setState(() => _pressed = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: border, width: 1),
                  boxShadow: _focused
                      ? [
                          BoxShadow(
                            color: c.accent.withValues(alpha: 0.28),
                            blurRadius: 0,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
                child: IconTheme.merge(
                  data: IconThemeData(
                    size: 18,
                    color: widget.active ? ink : c.textSecondary,
                  ),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: widget.active ? ink : c.textSecondary,
                    ),
                    child: widget.child,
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

/// shadcn/ui Slider: 4px track, black active range, white bordered thumb,
/// hover ring, keyboard arrows, drag and click-to-seek.
class ShadcnSlider extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double>? onChanged;
  final String? semanticLabel;

  const ShadcnSlider({
    super.key,
    required this.value,
    this.min = 0,
    this.max = 1,
    this.divisions,
    required this.onChanged,
    this.semanticLabel,
  });

  @override
  State<ShadcnSlider> createState() => _ShadcnSliderState();
}

class _ShadcnSliderState extends State<ShadcnSlider> {
  bool _hovered = false;
  bool _focused = false;
  bool _dragging = false;

  double get _fraction {
    final span = widget.max - widget.min;
    if (span <= 0) return 0;
    return ((widget.value - widget.min) / span).clamp(0.0, 1.0);
  }

  void _setFromDx(double dx, double width) {
    if (widget.onChanged == null) return;
    const inset = 8.0;
    final usable = (width - inset * 2).clamp(1.0, double.infinity);
    var fraction = ((dx - inset) / usable).clamp(0.0, 1.0);
    if (widget.divisions != null && widget.divisions! > 0) {
      fraction = (fraction * widget.divisions!).round() / widget.divisions!;
    }
    final raw = widget.min + fraction * (widget.max - widget.min);
    widget.onChanged!(raw.clamp(widget.min, widget.max).toDouble());
  }

  void _step(int direction) {
    if (widget.onChanged == null) return;
    final step = widget.divisions != null && widget.divisions! > 0
        ? (widget.max - widget.min) / widget.divisions!
        : (widget.max - widget.min) / 100;
    final next = (widget.value + step * direction)
        .clamp(widget.min, widget.max)
        .toDouble();
    if (next != widget.value) widget.onChanged!(next);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final enabled = widget.onChanged != null;
    final percent = (_fraction * 100).round();

    return Semantics(
      slider: true,
      enabled: enabled,
      label: widget.semanticLabel,
      value: '$percent%',
      increasedValue: '${(percent + 1).clamp(0, 100)}%',
      decreasedValue: '${(percent - 1).clamp(0, 100)}%',
      onIncrease: enabled ? () => _step(1) : null,
      onDecrease: enabled ? () => _step(-1) : null,
      child: Focus(
        canRequestFocus: enabled,
        onFocusChange: (v) {
          if (mounted) setState(() => _focused = v);
        },
        onKeyEvent: (node, event) {
          if (!enabled) return KeyEventResult.ignored;
          if (event is KeyDownEvent) {
            if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
                event.logicalKey == LogicalKeyboardKey.arrowDown) {
              _step(-1);
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
                event.logicalKey == LogicalKeyboardKey.arrowUp) {
              _step(1);
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          cursor: enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: (_) {
            if (mounted) setState(() => _hovered = true);
          },
          onExit: (_) {
            if (mounted) {
              setState(() {
                _hovered = false;
                _dragging = false;
              });
            }
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final usable = (width - 16).clamp(1.0, double.infinity);
              final thumbX = 8 + usable * _fraction;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: enabled
                    ? (d) => _setFromDx(d.localPosition.dx, width)
                    : null,
                onHorizontalDragStart: enabled
                    ? (d) {
                        setState(() => _dragging = true);
                        _setFromDx(d.localPosition.dx, width);
                      }
                    : null,
                onHorizontalDragUpdate: enabled
                    ? (d) => _setFromDx(d.localPosition.dx, width)
                    : null,
                onHorizontalDragEnd: enabled
                    ? (_) => setState(() => _dragging = false)
                    : null,
                onHorizontalDragCancel: enabled
                    ? () => setState(() => _dragging = false)
                    : null,
                child: SizedBox(
                  height: 34,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: c.surfaceStrong,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        width: thumbX,
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: enabled
                                ? c.accent
                                : c.textSecondary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      AnimatedPositioned(
                        duration: _dragging
                            ? Duration.zero
                            : const Duration(milliseconds: 90),
                        curve: Curves.easeOut,
                        left: thumbX - 10,
                        top: 7,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 100),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: c.toggleThumbOn,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: enabled
                                  ? c.accent
                                  : c.textSecondary,
                              width: 2,
                            ),
                            boxShadow: [
                              if (_hovered || _dragging || _focused)
                                BoxShadow(
                                  color: c.accent.withValues(alpha: 0.16),
                                  blurRadius: 0,
                                  spreadRadius: _focused ? 4 : 3,
                                ),
                              BoxShadow(
                                color: c.shadow.withValues(alpha: 0.12),
                                blurRadius: 3,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class ShadcnOption<T> {
  final T value;
  final String label;
  final String? description;

  const ShadcnOption({
    required this.value,
    required this.label,
    this.description,
  });
}

/// shadcn/ui Select popup: centered dialog with popover surface, shadow,
/// check-mark selected item, hover row highlight and keyboard activation.
Future<T?> showShadcnSelect<T>({
  required BuildContext context,
  required String title,
  required T currentValue,
  required List<ShadcnOption<T>> options,
  String? description,
}) {
  final c = context.appColors;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: c.shadow.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 380,
                constraints: const BoxConstraints(maxHeight: 460),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: c.surfaceBorder),
                  boxShadow: [
                    BoxShadow(
                      color: c.shadow.withValues(alpha: 0.14),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                    BoxShadow(
                      color: c.shadow.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: _ShadcnSelectDialog<T>(
                  title: title,
                  description: description,
                  currentValue: currentValue,
                  options: options,
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _ShadcnSelectDialog<T> extends StatefulWidget {
  final String title;
  final String? description;
  final T currentValue;
  final List<ShadcnOption<T>> options;

  const _ShadcnSelectDialog({
    required this.title,
    required this.description,
    required this.currentValue,
    required this.options,
  });

  @override
  State<_ShadcnSelectDialog<T>> createState() => _ShadcnSelectDialogState<T>();
}

class _ShadcnSelectDialogState<T> extends State<_ShadcnSelectDialog<T>> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).maybePop();
        },
      },
      child: Focus(
        autofocus: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.01,
                      color: c.textPrimary,
                    ),
                  ),
                  if (widget.description != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      widget.description!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Divider(height: 1, color: c.surfaceBorder),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(4),
                children: [
                  for (var i = 0; i < widget.options.length; i++)
                    _ShadcnSelectItem<T>(
                      option: widget.options[i],
                      selected: widget.options[i].value == widget.currentValue,
                      hovered: _hoveredIndex == i,
                      onHover: (hovering) {
                        if (mounted) {
                          setState(() => _hoveredIndex = hovering ? i : null);
                        }
                      },
                      onTap: () =>
                          Navigator.of(context).pop(widget.options[i].value),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShadcnSelectItem<T> extends StatefulWidget {
  final ShadcnOption<T> option;
  final bool selected;
  final bool hovered;
  final ValueChanged<bool> onHover;
  final VoidCallback onTap;

  const _ShadcnSelectItem({
    required this.option,
    required this.selected,
    required this.hovered,
    required this.onHover,
    required this.onTap,
  });

  @override
  State<_ShadcnSelectItem<T>> createState() => _ShadcnSelectItemState<T>();
}

class _ShadcnSelectItemState<T> extends State<_ShadcnSelectItem<T>> {
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final bg = _pressed
        ? c.surfaceBorder
        : widget.hovered
        ? c.surfaceSubtle
        : Colors.transparent;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.option.label,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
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
              widget.onTap();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) => widget.onHover(true),
          onExit: (_) {
            widget.onHover(false);
            if (mounted) setState(() => _pressed = false);
          },
          child: Listener(
            onPointerDown: (_) => setState(() => _pressed = true),
            onPointerUp: (_) => setState(() => _pressed = false),
            onPointerCancel: (_) => setState(() => _pressed = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                  border: _focused
                      ? Border.all(color: c.surfaceStrong)
                      : null,
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.option.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: c.textPrimary,
                            ),
                          ),
                          if (widget.option.description != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              widget.option.description!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (widget.selected)
                      Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: c.accent,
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

/// shadcn/ui-styled time picker popup (hour / minute wheels + AM/PM toggle).
Future<TimeOfDay?> showShadcnTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  required String title,
}) {
  final c = context.appColors;
  return showGeneralDialog<TimeOfDay>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: c.shadow.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 340,
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: c.surfaceBorder),
                  boxShadow: [
                    BoxShadow(
                      color: c.shadow.withValues(alpha: 0.14),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                    BoxShadow(
                      color: c.shadow.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: _ShadcnTimePickerDialog(
                  initialTime: initialTime,
                  title: title,
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _ShadcnTimePickerDialog extends StatefulWidget {
  final TimeOfDay initialTime;
  final String title;

  const _ShadcnTimePickerDialog({
    required this.initialTime,
    required this.title,
  });

  @override
  State<_ShadcnTimePickerDialog> createState() =>
      _ShadcnTimePickerDialogState();
}

class _ShadcnTimePickerDialogState extends State<_ShadcnTimePickerDialog> {
  late int _hour24;
  late int _minute;

  @override
  void initState() {
    super.initState();
    _hour24 = widget.initialTime.hour;
    _minute = widget.initialTime.minute;
  }

  bool get _use24h => MediaQuery.of(context).alwaysUse24HourFormat;
  bool get _isPm => _hour24 >= 12;
  int get _hour12 => (_hour24 % 12 == 0) ? 12 : _hour24 % 12;

  void _setHour12(int h12, bool pm) {
    final base = h12 % 12;
    setState(() => _hour24 = pm ? base + 12 : base);
  }

  void _setMinute(int m) => setState(() => _minute = m);

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).maybePop();
        },
      },
      child: Focus(
        autofocus: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.01,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    MaterialLocalizations.of(context).formatTimeOfDay(
                      TimeOfDay(hour: _hour24, minute: _minute),
                    ),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: c.surfaceBorder),
            if (!_use24h)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: ShadcnButton(
                        label: 'AM',
                        expand: true,
                        size: ShadcnButtonSize.sm,
                        variant: !_isPm
                            ? ShadcnButtonVariant.primary
                            : ShadcnButtonVariant.outline,
                        onPressed: () => _setHour12(_hour12, false),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ShadcnButton(
                        label: 'PM',
                        expand: true,
                        size: ShadcnButtonSize.sm,
                        variant: _isPm
                            ? ShadcnButtonVariant.primary
                            : ShadcnButtonVariant.outline,
                        onPressed: () => _setHour12(_hour12, true),
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(
              height: 220,
              child: Row(
                children: [
                  Expanded(
                    child: _WheelColumn(
                      label: 'Hour',
                      itemCount: _use24h ? 24 : 12,
                      valueIndex: _use24h ? _hour24 : _hour12 - 1,
                      labelBuilder: (i) => _use24h
                          ? i.toString().padLeft(2, '0')
                          : (i + 1).toString().padLeft(2, '0'),
                      onSelected: (i) => _use24h
                          ? setState(() => _hour24 = i)
                          : _setHour12(i + 1, _isPm),
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: c.surfaceBorder,
                  ),
                  Expanded(
                    child: _WheelColumn(
                      label: 'Minute',
                      itemCount: 60,
                      valueIndex: _minute,
                      labelBuilder: (i) => i.toString().padLeft(2, '0'),
                      onSelected: _setMinute,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: c.surfaceBorder),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ShadcnButton(
                    label: MaterialLocalizations.of(context).cancelButtonLabel,
                    variant: ShadcnButtonVariant.ghost,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 6),
                  ShadcnButton(
                    label: MaterialLocalizations.of(context).okButtonLabel,
                    onPressed: () => Navigator.of(context).pop(
                      TimeOfDay(hour: _hour24, minute: _minute),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WheelColumn extends StatefulWidget {
  final String label;
  final int itemCount;
  final int valueIndex;
  final String Function(int index) labelBuilder;
  final ValueChanged<int> onSelected;

  const _WheelColumn({
    required this.label,
    required this.itemCount,
    required this.valueIndex,
    required this.labelBuilder,
    required this.onSelected,
  });

  @override
  State<_WheelColumn> createState() => _WheelColumnState();
}

class _WheelColumnState extends State<_WheelColumn> {
  late final ScrollController _controller;
  int? _hovered;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController(
      initialScrollOffset: (widget.valueIndex * 32.0 - 64).clamp(0.0, 99999.0),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            widget.label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _controller,
            itemExtent: 32,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            itemCount: widget.itemCount,
            itemBuilder: (context, i) {
              final selected = i == widget.valueIndex;
              final hovered = i == _hovered;
              return FocusableActionDetector(
                mouseCursor: SystemMouseCursors.click,
                shortcuts: const {
                  SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
                  SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
                },
                actions: {
                  ActivateIntent: CallbackAction<ActivateIntent>(
                    onInvoke: (_) {
                      widget.onSelected(i);
                      return null;
                    },
                  ),
                },
                child: MouseRegion(
                  onEnter: (_) => setState(() => _hovered = i),
                  onExit: (_) => setState(() => _hovered = null),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onSelected(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 100),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? c.accent
                            : hovered
                            ? c.surfaceSubtle
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        widget.labelBuilder(i),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: selected
                              ? c.primaryActionOn
                              : c.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Lumen Card: warm white surface, soft border, 16px radius, warm shadow.
class ShadcnCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final Color? color;
  final Color? borderColor;

  const ShadcnCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.margin,
    this.radius = 16,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? c.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? c.surfaceBorder),
        boxShadow: [
          BoxShadow(
            color: c.shadow.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// shadcn/ui Progress: 4px rounded muted track with solid black indicator.
class ShadcnProgress extends StatelessWidget {
  final double value;
  final double height;

  const ShadcnProgress({super.key, required this.value, this.height = 6});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fraction = value.isFinite ? value.clamp(0.0, 1.0) : 0.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: c.surfaceStrong),
            ),
            FractionallySizedBox(
              widthFactor: fraction,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: c.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ShadcnTabItem<T> {
  final T value;
  final String label;
  final IconData? icon;

  const ShadcnTabItem({required this.value, required this.label, this.icon});
}

/// shadcn/ui Tabs (default): muted pill strip, active trigger white with
/// shadow-sm and dark text.
class ShadcnTabs<T> extends StatelessWidget {
  final List<ShadcnTabItem<T>> items;
  final T selected;
  final ValueChanged<T> onSelected;

  const ShadcnTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) children.add(const SizedBox(width: 8));
      final item = items[i];
      children.add(
        Expanded(
          child: _ShadcnTabTrigger<T>(
            item: item,
            selected: item.value == selected,
            onTap: () => onSelected(item.value),
          ),
        ),
      );
    }
    return SizedBox(height: 48, child: Row(children: children));
  }
}

class _ShadcnTabTrigger<T> extends StatefulWidget {
  final ShadcnTabItem<T> item;
  final bool selected;
  final VoidCallback onTap;

  const _ShadcnTabTrigger({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_ShadcnTabTrigger<T>> createState() => _ShadcnTabTriggerState<T>();
}

class _ShadcnTabTriggerState<T> extends State<_ShadcnTabTrigger<T>> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final selected = widget.selected;
    final fg = selected ? c.primaryActionOn : c.textPrimary;
    final iconColor = selected ? c.primaryActionOn : c.accent;
    final bg = selected
        ? (_pressed
              ? AppColors.brandPressed
              : _hovered
              ? AppColors.brandHover
              : c.accent)
        : (_pressed
              ? c.surfaceStrong
              : _hovered
              ? c.surfaceSubtle
              : c.surface);

    return Semantics(
      button: true,
      selected: selected,
      label: widget.item.label,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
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
              widget.onTap();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) {
            if (mounted) setState(() => _hovered = true);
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
            onPointerDown: (_) => setState(() => _pressed = true),
            onPointerUp: (_) => setState(() => _pressed = false),
            onPointerCancel: (_) => setState(() => _pressed = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? Colors.transparent : c.surfaceBorder,
                  ),
                  boxShadow: [
                    if (selected)
                      BoxShadow(
                        color: c.accent.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    if (_focused)
                      BoxShadow(
                        color: c.accent.withValues(alpha: 0.3),
                        blurRadius: 0,
                        spreadRadius: 3,
                      ),
                  ],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.item.icon != null) ...[
                          Icon(widget.item.icon, size: 18, color: iconColor),
                          const SizedBox(width: 7),
                        ],
                        Text(
                          widget.item.label,
                          maxLines: 1,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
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
    );
  }
}

class ShadcnToggleItem<T> {
  final T value;
  final String label;
  final IconData? icon;

  const ShadcnToggleItem({
    required this.value,
    required this.label,
    this.icon,
  });
}

/// Lumen ToggleGroup: row of independent rounded selectable tiles.
class ShadcnToggleGroup<T> extends StatelessWidget {
  final List<ShadcnToggleItem<T>> items;
  final Set<T> selected;
  final ValueChanged<T> onToggle;

  const ShadcnToggleGroup({
    super.key,
    required this.items,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) children.add(const SizedBox(width: 8));
      final item = items[i];
      children.add(
        Expanded(
          child: _ShadcnToggleGroupItem<T>(
            item: item,
            active: selected.contains(item.value),
            onTap: () => onToggle(item.value),
          ),
        ),
      );
    }
    return SizedBox(height: 48, child: Row(children: children));
  }
}

class _ShadcnToggleGroupItem<T> extends StatefulWidget {
  final ShadcnToggleItem<T> item;
  final bool active;
  final VoidCallback onTap;

  const _ShadcnToggleGroupItem({
    required this.item,
    required this.active,
    required this.onTap,
  });

  @override
  State<_ShadcnToggleGroupItem<T>> createState() =>
      _ShadcnToggleGroupItemState<T>();
}

class _ShadcnToggleGroupItemState<T>
    extends State<_ShadcnToggleGroupItem<T>> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final active = widget.active;
    final bg = active
        ? (_pressed
              ? AppColors.brandPressed
              : _hovered
              ? AppColors.brandHover
              : c.accent)
        : (_pressed
              ? c.surfaceStrong
              : _hovered
              ? c.surfaceSubtle
              : c.surface);
    final fg = active ? c.primaryActionOn : c.textPrimary;
    final iconColor = active ? c.primaryActionOn : c.accent;

    return Semantics(
      button: true,
      toggled: active,
      label: widget.item.label,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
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
              widget.onTap();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) {
            if (mounted) setState(() => _hovered = true);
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
            onPointerDown: (_) => setState(() => _pressed = true),
            onPointerUp: (_) => setState(() => _pressed = false),
            onPointerCancel: (_) => setState(() => _pressed = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: active ? Colors.transparent : c.surfaceBorder,
                  ),
                  boxShadow: [
                    if (active)
                      BoxShadow(
                        color: c.accent.withValues(alpha: 0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    if (_focused)
                      BoxShadow(
                        color: c.accent.withValues(alpha: 0.3),
                        blurRadius: 0,
                        spreadRadius: 3,
                      ),
                  ],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.item.icon != null) ...[
                          Icon(widget.item.icon, size: 17, color: iconColor),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          widget.item.label,
                          maxLines: 1,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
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
    );
  }
}
