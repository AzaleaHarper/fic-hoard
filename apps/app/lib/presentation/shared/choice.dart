import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// One thing chosen from a few, with its name beside it: read out as one
/// ("Shelf, Reading"), not as a label and then a nameless list.
class Choice<T> extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    super.key,
  });

  final String label;
  final T value;

  /// Each thing that can be chosen, with what it is called.
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    // The name above, the list under it as wide as there is room for (a
    // fandom's name can be long, and print can be large): what does not
    // fit is cut short with "…", never drawn over what is beside it.
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainer,
                border: Border.all(color: colors.edge),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: DropdownButton<T>(
                  value: value,
                  isExpanded: true,
                  underline: const SizedBox.shrink(),
                  borderRadius: BorderRadius.circular(10),
                  dropdownColor: theme.colorScheme.surfaceContainer,
                  style: theme.textTheme.bodyLarge,
                  items: [
                    for (final (index, (option, name)) in options.indexed)
                      DropdownMenuItem(
                        value: option,
                        child: _Jumpable(
                          index: index,
                          names: [for (final (_, name) in options) name],
                          child: Text(name, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                  ],
                  // The list never offers "nothing": what comes back is
                  // one of the options.
                  onChanged: (chosen) => onChanged(chosen as T),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of the choices in an open list, known by its place in it: what is
/// typed while the list is open goes to the choice that begins with it,
/// as in any list on a computer ("s" for a fandom that starts with S).
class _Jumpable extends StatefulWidget {
  const new({required this.index, required this.names, required this.child});

  final int index;

  /// What every choice of the list is called, in order.
  final List<String> names;
  final Widget child;

  @override
  State<_Jumpable> createState() => _JumpableState();
}

class _JumpableState extends State<_Jumpable> {
  bool _listed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only in the open list: the closed one also holds its choices, to
    // know how wide it has to be.
    final open = ModalRoute.of(context) is PopupRoute;
    if (open && !_listed) {
      _listed = true;
      _typeAhead.add(this);
    }
  }

  @override
  void dispose() {
    if (_listed) _typeAhead.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

final _typeAhead = _TypeAhead();

/// Listens to the keyboard while a list of choices is open. There is one
/// open list at a time.
class _TypeAhead {
  final _shown = <int, _JumpableState>{};
  String _typed = '';
  Duration _last = Duration.zero;

  // How long a pause starts a new word.
  static const _pause = Duration(seconds: 1);

  void add(_JumpableState choice) {
    if (_shown.isEmpty) {
      _typed = '';
      HardwareKeyboard.instance.addHandler(_key);
    }
    _shown[choice.widget.index] = choice;
  }

  void remove(_JumpableState choice) {
    if (_shown[choice.widget.index] == choice) {
      _shown.remove(choice.widget.index);
    }
    if (_shown.isEmpty) HardwareKeyboard.instance.removeHandler(_key);
  }

  bool _key(KeyEvent event) {
    if (event is! KeyDownEvent || _shown.isEmpty) return false;
    final keys = HardwareKeyboard.instance;
    if (keys.isControlPressed || keys.isMetaPressed || keys.isAltPressed) {
      return false;
    }
    final letter = event.character;
    if (letter == null || letter.trim().isEmpty && _typed.isEmpty) {
      return false;
    }
    if (letter.runes.length != 1 || letter.runes.first < 0x20) return false;
    if (event.timeStamp - _last > _pause) _typed = '';
    _last = event.timeStamp;
    _typed += letter.toLowerCase();

    final names = [
      for (final name in _shown.values.first.widget.names) name.toLowerCase(),
    ];
    // The same letter again and again goes through everything that
    // begins with it; anything else is the beginning of a name.
    final again = _typed.runes.toSet().length == 1;
    final beginning = again ? String.fromCharCode(_typed.runes.first) : _typed;
    final found = [
      for (final (index, name) in names.indexed)
        if (name.startsWith(beginning)) index,
    ];
    if (found.isEmpty) return true;
    _go(again ? found[(_typed.runes.length - 1) % found.length] : found.first);
    return true;
  }

  // Brings the choice at [index] into the list (a long list draws only
  // what is near the part showing), and puts the keyboard on it: Enter
  // then chooses it.
  void _go(int index) {
    final any = _shown.values.first;
    final list = Scrollable.maybeOf(any.context)?.position;
    if (list != null) {
      list.jumpTo(
        (index * kMinInteractiveDimension)
            .clamp(0, list.maxScrollExtent)
            .toDouble(),
      );
    }
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        final choice = _shown[index];
        if (choice != null && choice.mounted) {
          Focus.maybeOf(choice.context)?.requestFocus();
        }
      })
      ..scheduleFrame();
  }
}
