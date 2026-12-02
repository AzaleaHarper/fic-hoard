import 'dart:math' as math;

import 'package:fic_hoard/core/theme.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// From this width the places join a bar along the top; under it they are
/// along the bottom, where a thumb reaches.
const _wide = 720.0;

/// Names the bar of places, wherever it is, for whoever looks for it.
const _barKey = Key('places');

/// The widest a column of reading gets.
const _column = 760.0;

/// The four places of the app, around whichever is open.
class AppShell extends StatelessWidget {
  const new({required this.place, super.key});

  final StatefulNavigationShell place;

  // Pressing the place that is open goes back to its first screen.
  void _open(int index) =>
      place.goBranch(index, initialLocation: index == place.currentIndex);

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final places = [
      (words.tabHome, Icons.home_outlined),
      (words.tabDiscover, Icons.auto_awesome_outlined),
      (words.tabHoard, Icons.local_library_outlined),
      (words.tabAccount, Icons.person_outline),
    ];
    final wide = MediaQuery.sizeOf(context).width >= _wide;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: wide
            ? Column(
                children: [
                  _TopBar(
                    key: _barKey,
                    places: places,
                    open: place.currentIndex,
                    onOpen: _open,
                  ),
                  Expanded(child: place),
                ],
              )
            : place,
      ),
      bottomNavigationBar: wide
          ? null
          : _BottomBar(
              key: _barKey,
              places: places,
              open: place.currentIndex,
              onOpen: _open,
            ),
    );
  }
}

typedef _Place = (String name, IconData icon);

class _BottomBar extends StatelessWidget {
  const new({
    required this.places,
    required this.open,
    required this.onOpen,
    super.key,
  });

  final List<_Place> places;
  final int open;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = HoardColors.of(context);
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        backgroundColor: colors.brand,
        indicatorColor: colors.onBrand,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colors.brand
                : colors.onBrand,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: colors.onBrand,
            fontSize: 13,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w400,
          ),
        ),
      ),
      child: NavigationBar(
        selectedIndex: open,
        onDestinationSelected: onOpen,
        destinations: [
          for (final (name, icon) in places)
            NavigationDestination(icon: Icon(icon), label: name),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const new({
    required this.places,
    required this.open,
    required this.onOpen,
    super.key,
  });

  final List<_Place> places;
  final int open;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    return Material(
      color: colors.brand,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/icon.png',
                width: 34,
                height: 34,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              words.appName,
              style: TextStyle(
                color: colors.onBrand,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 12),
            for (final (index, (name, icon)) in places.indexed)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: _TopTab(
                  name: name,
                  icon: icon,
                  open: index == open,
                  onOpen: () => onOpen(index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TopTab extends StatelessWidget {
  const new({
    required this.name,
    required this.icon,
    required this.open,
    required this.onOpen,
  });

  final String name;
  final IconData icon;
  final bool open;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = HoardColors.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    return Semantics(
      button: true,
      selected: open,
      child: Material(
        color: open ? colors.onBrand.withValues(alpha: 0.15) : null,
        type: open ? MaterialType.canvas : MaterialType.transparency,
        shape: shape,
        child: InkWell(
          onTap: onOpen,
          customBorder: shape,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20, color: colors.onBrand),
                  const SizedBox(width: 8),
                  Text(
                    name,
                    style: TextStyle(
                      color: colors.onBrand,
                      fontSize: 15,
                      fontWeight: open ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What a place shows: one column that scrolls, no wider than is good to
/// read, in the middle of a wide window.
class PlaceBody extends StatelessWidget {
  const new({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ListView(
      padding: EdgeInsets.symmetric(
        horizontal: math.max(16, (box.maxWidth - _column) / 2),
        vertical: 18,
      ),
      children: children,
    ),
  );
}

/// A place whose screen has not been built in this app yet.
class ComingPage extends StatelessWidget {
  const new({required this.title, this.children = const [], super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return PlaceBody(
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
        ),
        const SizedBox(height: 8),
        Text(words.comingSoon),
        ...children,
      ],
    );
  }
}
