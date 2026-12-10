import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:material_ui/material_ui.dart';

/// The widest what a section says, and the boxes typed into, get: lines
/// that can be read, and boxes no longer than what goes in them.
const readableWidth = 560.0;

/// One part of a screen that does several things, with its name.
class Section extends StatelessWidget {
  const new({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: InPieces(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScreenHeading(
                3,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: readableWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: children,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// What came of something the reader asked for: read out when it appears.
class Notice extends StatelessWidget {
  const new({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SaidAsItChanges(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border.all(color: HoardColors.of(context).edge),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One of a list of things the reader has, each with what can be done
/// about it at the far edge (or under it, when there is no room beside).
class Listed extends StatelessWidget {
  const new({required this.title, required this.about, this.action, super.key});

  final String title;
  final String about;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.only(top: 10),
    child: Wrap(
      spacing: 12,
      runSpacing: 4,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          key: const Key('listed'),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [Text(title), Quiet(about)],
        ),
        ?action,
      ],
    ),
  );
}

/// Something secret shown once (a code, a token, a link), in a box of its
/// own. One press on it selects all of it, ready to copy; it never runs
/// off the screen.
class Secret extends StatefulWidget {
  const new(this.text, {required this.name, super.key});

  final String text;

  /// What is in the box, for someone who is read its letters one by one
  /// and does not see what is written over it.
  final String name;

  @override
  State<Secret> createState() => _SecretState();
}

class _SecretState extends State<Secret> {
  late final _shown = TextEditingController(text: widget.text);

  @override
  void didUpdateWidget(Secret old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _shown.text = widget.text;
  }

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Semantics(
      container: true,
      label: widget.name,
      child: TextField(
        autofillHints: notFilledIn,
        controller: _shown,
        // Shown, not typed into: no keyboard comes up for it.
        readOnly: true,
        maxLines: null,
        onTap: () => _shown.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _shown.text.length,
        ),
        style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
        decoration: const InputDecoration(
          isDense: true,
          // (Filled as every box is: lighter than the notice it is in.)
          filled: true,
          contentPadding: EdgeInsets.all(10),
          border: _plain,
          enabledBorder: _plain,
        ),
      ),
    ),
  );

  // (No line round it while it is only shown: the keyboard's place in it
  // is still drawn, as round any box.)
  static const _plain = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
    borderSide: BorderSide.none,
  );
}
