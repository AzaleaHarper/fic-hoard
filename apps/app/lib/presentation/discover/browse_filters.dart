import 'dart:async';

import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/filter_typing.dart';
import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/work/names.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// How long typing has to stop before what is typed is searched for.
const filterPause = Duration(milliseconds: 600);

/// What a Browse search is narrowed by, in a fold-out under the search
/// box: at its top the filters' own line of words (what the form writes,
/// and what can be typed instead), then the form, as Archive of Our Own's
/// and FanFiction.Net's own filters have it. Rating and genres are always
/// there; a fandom chosen brings its characters and pairings.
class BrowseFilters extends StatefulWidget {
  const new({required this.onChanged, super.key});

  /// A new line of filters: what is searched for next.
  final ValueChanged<String> onChanged;

  @override
  State<BrowseFilters> createState() => _BrowseFiltersState();
}

class _BrowseFiltersState extends State<BrowseFilters> {
  final _line = TextEditingController();
  final _lineFocus = FocusNode();
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _wordsFocus = FocusNode();
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    _line.dispose();
    _lineFocus.dispose();
    _from.dispose();
    _to.dispose();
    _wordsFocus.dispose();
    super.dispose();
  }

  /// The form changed something: the line says so at once, and it is
  /// searched for.
  void _choose(Filters to) {
    _pause?.cancel();
    final line = to.line;
    _line.value = TextEditingValue(
      text: line,
      selection: TextSelection.collapsed(offset: line.length),
    );
    widget.onChanged(line);
  }

  /// The line was typed into: searched for once typing stops.
  void _typed(String line) {
    _pause?.cancel();
    _pause = Timer(filterPause, () => widget.onChanged(line));
  }

  void _words() {
    _pause?.cancel();
    final chosen = Filters.parse(_line.text);
    _choose(chosen.withWords(min: _amount(_from.text), max: _amount(_to.text)));
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final folds = context.read<Folds>();
    final discover = context.watch<Discover>();
    final asked = discover.query.filters;
    // What was asked for, unless the reader is typing it: the line, and
    // the words boxes, follow it.
    if (!_lineFocus.hasFocus && _line.text != asked) {
      _line.text = asked;
    }
    final chosen = Filters.parse(_lineFocus.hasFocus ? _line.text : asked);
    if (!_wordsFocus.hasFocus) {
      final from = chosen.minWords == null ? '' : '${chosen.minWords}';
      final to = chosen.maxWords == null ? '' : '${chosen.maxWords}';
      if (_from.text != from) _from.text = from;
      if (_to.text != to) _to.text = to;
    }
    final label = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    Widget titled(String title, Widget child) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: label),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
    final allGenres = folds.isOpen('genres');
    final fandom = chosen.fandom;

    return ExpansionTile(
      initiallyExpanded: folds.isOpen('filters') || !chosen.isEmpty,
      onExpansionChanged: (open) => folds.set('filters', open),
      title: Text(
        words.browseFilters(chosen.count),
        style: theme.textTheme.titleSmall,
      ),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      shape: const Border(),
      collapsedShape: const Border(),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      expandedAlignment: Alignment.topLeft,
      children: [
        _FilterLine(
          controller: _line,
          focus: _lineFocus,
          onTyped: _typed,
          onSearch: (line) {
            _pause?.cancel();
            widget.onChanged(line);
          },
        ),
        titled(
          words.filterRating,
          _Chips(
            options: [
              for (final rating in Rating.values)
                (rating, words.ratingName(rating.name)),
            ],
            chosen: chosen.ratings,
            onChanged: (to) => _choose(chosen.withRatings(to.toSet())),
          ),
        ),
        titled(
          words.filterGenres,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Chips(
                options: [
                  for (final (index, genre) in genreNames.indexed)
                    if (allGenres || index < 8 || chosen.genres.contains(genre))
                      (genre, genre),
                ],
                chosen: chosen.genres.toSet(),
                onChanged: (to) => _choose(
                  chosen.withGenres([
                    for (final genre in genreNames)
                      if (to.contains(genre)) genre,
                  ]),
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => folds.set('genres', !allGenres)),
                child: Text(
                  allGenres ? words.filterFewerGenres : words.filterAllGenres,
                ),
              ),
            ],
          ),
        ),
        titled(
          words.filterFandom,
          _FandomBox(
            chosen: fandom,
            onChosen: (to) => _choose(chosen.withFandom(to)),
          ),
        ),
        if (fandom != null) ...[
          titled(
            words.filterCharacters,
            _NamesBox(
              name: words.filterCharacters,
              kind: 'character',
              fandom: fandom,
              chosen: chosen.characters,
              onChanged: (to) => _choose(chosen.withCharacters(to)),
            ),
          ),
          titled(
            words.filterRelationships,
            _NamesBox(
              name: words.filterRelationships,
              kind: 'relationship',
              fandom: fandom,
              chosen: chosen.relationships,
              onChanged: (to) => _choose(chosen.withRelationships(to)),
            ),
          ),
        ],
        titled(
          words.filterTagsIn,
          _NamesBox(
            name: words.filterTagsIn,
            kind: 'tag',
            fandom: fandom,
            chosen: chosen.tagsIn,
            onChanged: (to) => _choose(chosen.withTagsIn(to)),
          ),
        ),
        titled(
          words.filterTagsOut,
          _NamesBox(
            name: words.filterTagsOut,
            kind: 'tag',
            fandom: fandom,
            chosen: chosen.tagsOut,
            onChanged: (to) => _choose(chosen.withTagsOut(to)),
          ),
        ),
        titled(
          words.filterCategories,
          _Chips(
            options: [
              for (final category in categoryNames) (category, category),
            ],
            chosen: chosen.categories.toSet(),
            onChanged: (to) => _choose(
              chosen.withCategories([
                for (final category in categoryNames)
                  if (to.contains(category)) category,
              ]),
            ),
          ),
        ),
        titled(
          words.filterWarningsOut,
          _Chips(
            options: [
              for (final warning in Warning.values) (warning, warning.onSite),
            ],
            chosen: chosen.warningsOut.toSet(),
            onChanged: (to) => _choose(
              chosen.withWarningsOut([
                for (final warning in Warning.values)
                  if (to.contains(warning)) warning,
              ]),
            ),
          ),
        ),
        titled(
          words.filterWords,
          Focus(
            focusNode: _wordsFocus,
            // Left: what is in the boxes is searched for.
            onFocusChange: (focused) {
              if (!focused) _words();
            },
            child: Row(
              children: [
                for (final (index, (box, name)) in [
                  (_from, words.filterWordsFrom),
                  (_to, words.filterWordsTo),
                ].indexed) ...[
                  if (index > 0) const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: box,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _words(),
                      decoration: InputDecoration(
                        labelText: name,
                        hintText: words.filterWordsHint,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        CheckboxListTile(
          value: chosen.complete,
          title: Text(words.completionComplete),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: (on) => _choose(chosen.withComplete(on ?? false)),
        ),
        const SizedBox(height: 6),
        Choice<String?>(
          label: words.filterLanguage,
          value: languageNames.containsKey(chosen.language?.toLowerCase())
              ? chosen.language!.toLowerCase()
              : chosen.language,
          options: [
            (null, words.filterAnyLanguage),
            if (chosen.language case final typed?
                when !languageNames.containsKey(typed.toLowerCase()))
              (typed, typed),
            for (final language in languageNames.keys)
              (language, words.languageName(language)),
          ],
          onChanged: (to) => _choose(chosen.withLanguage(to)),
        ),
        if (!chosen.isEmpty) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _choose(Filters.none),
            child: Text(words.filterClear),
          ),
        ],
      ],
    );
  }
}

int? _amount(String typed) {
  final m = RegExp(
    r'^\s*([\d,]+)\s*(k)?\s*$',
    caseSensitive: false,
  ).firstMatch(typed);
  if (m == null) return null;
  final n = int.tryParse(m.group(1)!.replaceAll(',', ''));
  if (n == null) return null;
  return m.group(2) == null ? n : n * 1000;
}

/// A box that offers names under it, given room for them: when it is
/// typed into, it is brought up near the top of the screen, clear of the
/// keyboard and of the bar along the bottom.
void _roomBelow(BuildContext context, FocusNode focus) {
  focus.addListener(() {
    if (!focus.hasFocus) return;
    // (After the box's own move to show where the typing is, which would
    // otherwise end this one.)
    Timer(const Duration(milliseconds: 150), () {
      if (!context.mounted || !focus.hasFocus) return;
      Scrollable.ensureVisible(
        context,
        alignment: 0.05,
        duration: const Duration(milliseconds: 200),
      );
    });
  });
}

/// A row of things to tick, any number of them.
class _Chips<T> extends StatelessWidget {
  const new({
    required this.options,
    required this.chosen,
    required this.onChanged,
  });

  final List<(T, String)> options;
  final Set<T> chosen;
  final ValueChanged<Set<T>> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = HoardColors.of(context);
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (option, name) in options)
          FilterChip(
            label: Text(name),
            selected: chosen.contains(option),
            backgroundColor: theme.colorScheme.surfaceContainer,
            side: BorderSide(
              color: chosen.contains(option) ? colors.chosen : colors.edge,
            ),
            onSelected: (on) => onChanged(
              on ? {...chosen, option} : ({...chosen}..remove(option)),
            ),
          ),
      ],
    );
  }
}

/// One thing the filter string offers: what it writes, a word on what it
/// is, and what choosing it does.
typedef _Hint = ({String shown, String? note, VoidCallback choose});

/// The filters' own line of words, which offers, as it is typed into,
/// what could come next where the cursor is: the keys (`fandom:`,
/// `rating:`, …, each with a word on what it takes), then the chosen key's
/// values (the ratings, genres, languages; fandoms and, in the fandom
/// written, its characters and pairings, most fics first). A key chosen
/// goes on to offer its values; a value chosen is searched for at once.
/// With a keyboard: up and down go through what is offered, Tab takes one,
/// Escape puts the list away.
class _FilterLine extends StatefulWidget {
  const new({
    required this.controller,
    required this.focus,
    required this.onTyped,
    required this.onSearch,
  });

  final TextEditingController controller;
  final FocusNode focus;

  /// Typed into: searched for once typing stops.
  final ValueChanged<String> onTyped;

  /// To be searched for now.
  final ValueChanged<String> onSearch;

  @override
  State<_FilterLine> createState() => _FilterLineState();
}

class _FilterLineState extends State<_FilterLine> {
  List<_Hint> _hints = const [];
  List<GlobalKey> _spots = const [];
  int _lit = -1;
  bool _away = false;
  TextEditingValue? _seen;
  bool _seenFocus = false;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_moved);
    widget.focus
      ..addListener(_moved)
      ..onKeyEvent = _key;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_moved);
    widget.focus
      ..removeListener(_moved)
      ..onKeyEvent = null;
    super.dispose();
  }

  /// Typed into, the cursor moved, or the line was left or come back to.
  void _moved() {
    final value = widget.controller.value;
    final focus = widget.focus.hasFocus;
    if (value.text == _seen?.text &&
        value.selection == _seen?.selection &&
        focus == _seenFocus) {
      return;
    }
    // (Put away until something more is typed.)
    if (value.text != _seen?.text) _away = false;
    _seen = value;
    _seenFocus = focus;
    _offer();
  }

  void _write((String, int) to, {required bool search}) {
    final (line, cursor) = to;
    widget.controller.value = TextEditingValue(
      text: line,
      selection: TextSelection.collapsed(offset: cursor),
    );
    if (search) {
      widget.onSearch(line);
    } else {
      widget.onTyped(line);
    }
  }

  void _offer() {
    final asked = ++_asked;
    void show(List<_Hint> hints) {
      if (!mounted || asked != _asked) return;
      setState(() {
        _hints = hints;
        _spots = [for (final _ in hints) GlobalKey()];
        _lit = -1;
      });
    }

    final value = widget.controller.value;
    final cursor = value.selection.isValid
        ? value.selection.extentOffset
        : value.text.length;
    final typing = widget.focus.hasFocus && !_away
        ? FilterTyping.at(value.text, cursor)
        : null;
    if (typing == null) return show(const []);
    final words = AppLocalizations.of(context);
    final key = typing.key;
    if (key == null) {
      return show([
        for (final each in typing.keys)
          (
            shown: each.written,
            note: words.filterKeyNote(each.name),
            choose: () => _write(typing.withKey(each), search: false),
          ),
      ]);
    }
    _Hint valued(String value, [int? works]) => (
      shown: value,
      note: works == null ? null : words.filterFics(works),
      choose: () => _write(typing.withValue(value), search: true),
    );
    final discover = context.read<Discover>();
    switch (key) {
      case FilterKey.fandom:
        final names = {
          for (final fandom in discover.fandoms) fandom.fandom: fandom.works,
        };
        show([
          for (final name in matching(names.keys, typing.typed).take(8))
            valued(name, names[name]),
        ]);
      case FilterKey.character || FilterKey.pairing || FilterKey.tag:
        final kind = switch (key) {
          FilterKey.character => 'character',
          FilterKey.pairing => 'relationship',
          _ => 'tag',
        };
        unawaited(
          discover
              .names(
                kind,
                fandom: Filters.parse(value.text).fandom,
                typed: typing.typed,
              )
              .then(
                (names) => show([
                  for (final name in names) valued(name.name, name.works),
                ]),
              ),
        );
      case FilterKey.rating ||
          FilterKey.genre ||
          FilterKey.category ||
          FilterKey.warning ||
          FilterKey.wordsOver ||
          FilterKey.wordsUnder ||
          FilterKey.complete ||
          FilterKey.language ||
          FilterKey.author ||
          FilterKey.site:
        show([for (final each in typing.fixedValues.take(8)) valued(each)]);
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (_hints.isEmpty || event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      final by = key == LogicalKeyboardKey.arrowDown ? 1 : -1;
      setState(() => _lit = (_lit + by).clamp(0, _hints.length - 1));
      // (Down the list, where it scrolls.)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // (Unless what was lit has gone: taken, or the list changed.)
        if (!mounted || _lit < 0 || _lit >= _spots.length) return;
        final spot = _spots[_lit].currentContext;
        if (spot != null && spot.mounted) {
          Scrollable.ensureVisible(
            spot,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          );
        }
      });
      return KeyEventResult.handled;
    }
    // Tab takes what the arrows lit, and only that: otherwise (nothing lit,
    // or Shift+Tab) the keyboard goes on to the next thing, as it does from
    // any box, and nothing is written.
    if (key == LogicalKeyboardKey.tab &&
        event is KeyDownEvent &&
        _lit >= 0 &&
        !HardwareKeyboard.instance.isShiftPressed) {
      _hints[_lit].choose();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      setState(() {
        _away = true;
        _hints = const [];
      });
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    const mono = TextStyle(fontFamily: 'monospace');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // (Room above for the box's name, drawn on its edge.)
        const SizedBox(height: 8),
        TextField(
          controller: widget.controller,
          focusNode: widget.focus,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.search,
          // (All of it shown, over as many lines as it takes: Enter
          // searches.)
          keyboardType: TextInputType.text,
          minLines: 1,
          maxLines: 5,
          style: mono,
          onChanged: widget.onTyped,
          onSubmitted: widget.onSearch,
          decoration: InputDecoration(
            labelText: words.filterLine,
            hintText: words.filterLineHint,
            helperText: words.filterLineHelp,
            helperMaxLines: 3,
          ),
        ),
        if (_hints.isNotEmpty)
          // (Part of the line, for a press on it: the line is not left.
          // Not stops for Tab: the arrows go through them, and Tab goes on
          // past them. A stop here would take the keyboard off the line,
          // which puts them away, which puts the keyboard back on the line:
          // a trap.)
          TextFieldTapRegion(
            child: ExcludeFocus(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Material(
                  elevation: 2,
                  color: theme.colorScheme.surfaceContainerHigh,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: colors.edge),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [
                        for (final (index, hint) in _hints.indexed)
                          ListTile(
                            key: _spots[index],
                            dense: true,
                            selected: index == _lit,
                            title: Wrap(
                              spacing: 12,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(hint.shown, style: mono),
                                if (hint.note case final note?)
                                  Text(
                                    note,
                                    style: TextStyle(color: colors.muted),
                                  ),
                              ],
                            ),
                            onTap: hint.choose,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The fandom: a box that offers fandoms as it is typed into (the
/// reader's own when it is empty), most fics first.
class _FandomBox extends StatefulWidget {
  const new({required this.chosen, required this.onChosen});

  final String? chosen;
  final ValueChanged<String?> onChosen;

  @override
  State<_FandomBox> createState() => _FandomBoxState();
}

class _FandomBoxState extends State<_FandomBox> {
  final _typed = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _roomBelow(context, _focus);
    _typed.text = widget.chosen ?? '';
    // Left with something typed and not chosen: what is typed is the
    // fandom; left empty: any fandom.
    _focus.addListener(() {
      if (_focus.hasFocus) return;
      final typed = _typed.text.trim();
      if (typed != (widget.chosen ?? '')) {
        widget.onChosen(typed.isEmpty ? null : typed);
      }
    });
  }

  @override
  void didUpdateWidget(_FandomBox old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _typed.text != (widget.chosen ?? '')) {
      _typed.text = widget.chosen ?? '';
    }
  }

  @override
  void dispose() {
    _typed.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final discover = context.watch<Discover>();
    final hoard = context.watch<Hoard>();
    final all = discover.fandoms;
    final mine = {for (final name in hoard.fandoms) fandomKey(name)};
    return RawAutocomplete<Fandom>(
      textEditingController: _typed,
      focusNode: _focus,
      displayStringForOption: (fandom) => fandom.fandom,
      optionsBuilder: (typed) {
        final want = fold(typed.text);
        if (want.isEmpty || typed.text == widget.chosen) {
          // The reader's own, most fics first.
          return all.where((fandom) => mine.contains(fandom.key)).take(8);
        }
        return all
            .where(
              (fandom) =>
                  fold(fandom.fandom).contains(want) ||
                  fandom.key.contains(want),
            )
            .take(8);
      },
      onSelected: (fandom) {
        widget.onChosen(fandom.fandom);
        _focus.unfocus();
      },
      // (Named for a screen reader by the title over it, as for the eye.)
      fieldViewBuilder: (context, controller, focus, submit) => Semantics(
        label: words.filterFandom,
        child: TextField(
          controller: controller,
          focusNode: focus,
          autocorrect: false,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) {
            submit();
            focus.unfocus();
          },
          decoration: InputDecoration(
            hintText: words.browseAnyFandom,
            suffixIcon: widget.chosen == null
                ? null
                : IconButton(
                    tooltip: words.filterClearFandom,
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      controller.clear();
                      widget.onChosen(null);
                    },
                  ),
          ),
        ),
      ),
      optionsViewBuilder: (context, choose, options) => _Offered(
        heading: fold(_typed.text).isEmpty ? words.filterYourFandoms : null,
        options: [
          for (final fandom in options)
            (
              () => choose(fandom),
              words.browseFandomCount(fandom.fandom, fandom.works),
            ),
        ],
      ),
    );
  }
}

/// Characters, pairings or tags: those chosen, each with a way to take it
/// away, and a box that offers more as it is typed into (most fics
/// first, within the fandom chosen). What is typed and not offered can be
/// chosen too.
class _NamesBox extends StatefulWidget {
  const new({
    required this.name,
    required this.kind,
    required this.fandom,
    required this.chosen,
    required this.onChanged,
  });

  /// What the box is called (its title above it): a screen reader's name
  /// for it, which its hint is not.
  final String name;

  /// character, relationship or tag.
  final String kind;
  final String? fandom;
  final List<String> chosen;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_NamesBox> createState() => _NamesBoxState();
}

class _NamesBoxState extends State<_NamesBox> {
  final _typed = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _roomBelow(context, _focus);
  }

  @override
  void dispose() {
    _typed.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add(String name) {
    final clean = name.trim();
    _typed.clear();
    if (clean.isEmpty ||
        widget.chosen.any((each) => fold(each) == fold(clean))) {
      return;
    }
    widget.onChanged([...widget.chosen, clean]);
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final discover = context.read<Discover>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.chosen.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final name in widget.chosen)
                InputChip(
                  label: Text(name),
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainer,
                  side: BorderSide(color: HoardColors.of(context).chosen),
                  deleteButtonTooltipMessage: words.filterRemove(name),
                  onDeleted: () => widget.onChanged([
                    for (final each in widget.chosen)
                      if (each != name) each,
                  ]),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        RawAutocomplete<CatalogueName>(
          textEditingController: _typed,
          focusNode: _focus,
          displayStringForOption: (name) => name.name,
          optionsBuilder: (typed) async {
            final offered = await discover.names(
              widget.kind,
              fandom: widget.fandom,
              typed: typed.text,
            );
            return offered.where(
              (name) =>
                  !widget.chosen.any((each) => fold(each) == fold(name.name)),
            );
          },
          onSelected: (name) => _add(name.name),
          // (Named for a screen reader by the title over it, as it is for
          // the eye: "Type a name" says nothing of which box this is.)
          fieldViewBuilder: (context, controller, focus, submit) => Semantics(
            label: widget.name,
            child: TextField(
              controller: controller,
              focusNode: focus,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onSubmitted: _add,
              decoration: InputDecoration(hintText: words.filterTypeName),
            ),
          ),
          optionsViewBuilder: (context, choose, options) => _Offered(
            options: [
              for (final name in options)
                (
                  () => choose(name),
                  words.browseFandomCount(name.name, name.works),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What a box offers, under it.
class _Offered extends StatelessWidget {
  const new({required this.options, this.heading});

  final String? heading;
  final List<(VoidCallback, String)> options;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    final heading = this.heading;
    return Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 4,
        color: theme.colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.edge),
          borderRadius: BorderRadius.circular(10),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320, maxWidth: 420),
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            shrinkWrap: true,
            children: [
              if (heading != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    heading,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ),
              for (final (choose, name) in options)
                ListTile(dense: true, title: Text(name), onTap: choose),
            ],
          ),
        ),
      ),
    );
  }
}
