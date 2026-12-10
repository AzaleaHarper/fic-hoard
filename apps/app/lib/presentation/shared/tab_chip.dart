import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:material_ui/material_ui.dart';

/// One of a row of things to show, of which one is chosen: a shelf of the
/// hoard (with how many fics are on it), a list of Discover.
class TabChip extends StatelessWidget {
  const new({
    required this.name,
    required this.chosen,
    required this.onChosen,
    this.count,
    super.key,
  });

  final String name;
  final int? count;
  final bool chosen;
  final VoidCallback onChosen;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final count = this.count;
    // (Its colours, chosen or not, are every chip's: see AppTheme.)
    return ChoiceChip(
      selected: chosen,
      onSelected: (_) => onChosen(),
      showCheckmark: false,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      label: Text.rich(
        TextSpan(
          text: name,
          children: [
            if (count != null)
              TextSpan(
                text: '  ${number(context, count)}',
                style: const TextStyle(fontSize: 13),
              ),
          ],
        ),
        semanticsLabel: count == null ? null : words.shelfCount(count, name),
        style: TextStyle(
          fontWeight: chosen ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}
