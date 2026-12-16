import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/palette.dart' show AppColorAccess;
import '../theme/app_colors.dart';

/// Navigation destination data.
class NavDestination {
  final IconData icon;
  final String label;

  const NavDestination({
    required this.icon,
    required this.label,
  });
}

/// Bottom navigation styled as a flat black shadcn tab strip with a top
/// hairline border and an animated active underline.
class BottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<NavDestination> destinations;

  const BottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.navBackground,
        border: Border(top: BorderSide(color: colors.divider, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: List.generate(destinations.length, (index) {
              final dest = destinations[index];
              final selected = index == selectedIndex;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: selected,
                  label: dest.label,
                  child: InkWell(
                    onTap: () => onDestinationSelected(index),
                    child: _NavTab(
                      destination: dest,
                      selected: selected,
                      colors: colors,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final NavDestination destination;
  final bool selected;
  final ColorTokens colors;

  const _NavTab({
    required this.destination,
    required this.selected,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = colors.navActive;
    final inactiveColor = colors.navInactive;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          width: selected ? 18 : 0,
          height: 2,
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            color: activeColor,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        Icon(
          destination.icon,
          size: 18,
          color: selected ? activeColor : inactiveColor,
        ),
        const SizedBox(height: 3),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              destination.label,
              maxLines: 1,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
                color: selected ? activeColor : inactiveColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
