import 'package:material_ui/material_ui.dart';

/// A heading: the name of a screen, or of something on it. To a screen
/// reader a thing of its own, told by its own words: left to itself, what
/// stands beside a heading is told as part of it (a heading a whole part
/// of the screen long, with that part's buttons inside it).
///
/// [level] is how deep it is inside the app: the app's name over every
/// screen is the first level, a screen's own name the second, what is on
/// the screen the third. A page that stands alone says where its headings
/// start instead ([HeadingsFrom]).
class ScreenHeading extends StatelessWidget {
  const new(this.level, {required this.child, super.key});

  final int level;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    header: true,
    headingLevel: level - 2 + HeadingsFrom.of(context),
    child: child,
  );
}

/// The level of the name of the page that is under this, where it is not
/// the second: the privacy page, read before signing in, stands alone and
/// its name is the first heading on it.
class HeadingsFrom extends InheritedWidget {
  const new({required this.level, required super.child, super.key});

  final int level;

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HeadingsFrom>()?.level ?? 2;

  @override
  bool updateShouldNotify(HeadingsFrom old) => old.level != level;
}

/// What is under this is told to a screen reader piece by piece, each a
/// thing of its own and in its order: a heading, what is said under it,
/// what can be pressed. Left to itself, what is only said is folded into
/// one thing with whatever is around it: into the heading, or into a
/// group that is told before the heading in it.
class InPieces extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Semantics(explicitChildNodes: true, child: child);
}
