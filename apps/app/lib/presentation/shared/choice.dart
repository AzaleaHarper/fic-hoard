import 'package:fic_hoard/presentation/shared/theme.dart';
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
                    for (final (option, name) in options)
                      DropdownMenuItem(
                        value: option,
                        child: Text(name, overflow: TextOverflow.ellipsis),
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
