import 'dart:async';

import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/filter_typing.dart';
import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/work/names.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:fic_hoard/presentation/shared/enter_pressed.dart';
import 'package:fic_hoard/presentation/shared/fold.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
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
    // A part of the form under its title. To a screen reader the part is
    // one thing, named by the title, with its buttons and boxes in it: a
    // warning ticked is told as one of the "Warnings to leave out". (The
    // title is the part's name, and is not told again as words.) Where the
    // part [isOneBox], the title is that box's name, as it is for the eye:
    // the box says it, and nothing is told around the box.
    Widget titled(String title, Widget child, {bool isOneBox = false}) {
      final part = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Text(title, style: label)),
          const SizedBox(height: 6),
          child,
        ],
      );
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: isOneBox
            ? part
            : Semantics(
                container: true,
                explicitChildNodes: true,
                label: title,
                child: part,
              ),
      );
    }

    final allGenres = folds.isOpen('genres');
    final fandom = chosen.fandom;

    return Fold(
      open: folds.isOpen('filters') || !chosen.isEmpty,
      onChanged: (open) => folds.set('filters', open),
      title: Text(
        words.browseFilters(chosen.count),
        style: theme.textTheme.titleSmall,
      ),
      under: 12,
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
          isOneBox: true,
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
            // (Only watched: around the two boxes it is nothing to stop
            // on with the keyboard, and nothing to a screen reader.)
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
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
                      autofillHints: notFilledIn,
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
/// With a keyboard: up and down go through what is offered, Enter or Tab
/// takes the one they are on, Escape puts the list away.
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

class _FilterLineState extends State<_FilterLine> with _KeyboardWatched {
  final _none = _NoneLeft();
  List<_Hint> _hints = const [];
  int _lit = -1;
  bool _away = false;

  /// True from Enter taking what was lit until the box has said what was
  /// entered: that is not to be searched for as well.
  bool _took = false;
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
        _lit = -1;
      });
      _none.offers(
        context,
        hints.length,
        typing: widget.focus.hasFocus && !_away,
      );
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
      return KeyEventResult.handled;
    }
    // Tab takes what the arrows lit, and only that: otherwise (nothing lit,
    // or Shift+Tab) the keyboard goes on to the next thing, as it does from
    // any box, and nothing is written.
    if (key == LogicalKeyboardKey.tab &&
        event is KeyDownEvent &&
        !HardwareKeyboard.instance.isShiftPressed &&
        _takeLit()) {
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      setState(() {
        _away = true;
        _hints = const [];
      });
      _none.offers(context, 0, typing: false);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Takes what the arrows lit. False when nothing is lit.
  bool _takeLit() {
    final lit = _lit;
    if (lit < 0 || lit >= _hints.length) return false;
    _hints[lit].choose();
    return true;
  }

  // Enter takes what the arrows lit, as Tab does, and the line is not
  // left: a key taken goes on to offer its values. With nothing lit the
  // line is done with, and searched for as it is.
  //
  // (This is the key of a keyboard on glass. Enter pressed on a keyboard
  // of keys is taken before it comes to this: see [EnterPressed].)
  void _entered() {
    _took = _takeLit();
    if (_took) return;
    widget.controller.clearComposing();
    widget.focus.unfocus();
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
        EnterPressed(
          onEnter: _takeLit,
          child: Semantics(
            hint: keyboardThere ? words.filterOfferedKeys : null,
            child: TextField(
              autofillHints: notFilledIn,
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
              onEditingComplete: _entered,
              onSubmitted: (line) {
                if (_took) {
                  _took = false;
                } else {
                  widget.onSearch(line);
                }
              },
              decoration: InputDecoration(
                labelText: words.filterLine,
                hintText: words.filterLineHint,
                helperText: words.filterLineHelp,
                helperMaxLines: 3,
              ),
            ),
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
                child: _OffersTold(
                  options: [
                    for (final hint in _hints)
                      if (hint.note case final note?)
                        '${hint.shown} $note'
                      else
                        hint.shown,
                  ],
                  lit: _lit < 0 ? null : _lit,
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
                      child: _Rows(
                        children: [
                          for (final (index, hint) in _hints.indexed)
                            _Option(
                              lit: index == _lit,
                              // (Part of the page, which scrolls with it.)
                              page: true,
                              title: Wrap(
                                spacing: 12,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(hint.shown, style: mono),
                                  if (hint.note case final note?)
                                    Text(
                                      note,
                                      style: TextStyle(
                                        color: index == _lit
                                            ? colors.onChosen
                                            : colors.muted,
                                      ),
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

class _FandomBoxState extends State<_FandomBox> with _KeyboardWatched {
  final _typed = TextEditingController();
  final _focus = FocusNode();
  final GlobalKey _field = GlobalKey();
  final _none = _NoneLeft();

  // (Enter takes the first fandom offered from the start: for someone on
  // a keyboard it is lit from the start.)
  late final _inList = _InList(_field, fromTheStart: true);

  @override
  void initState() {
    super.initState();
    _roomBelow(context, _focus);
    _typed
      ..text = widget.chosen ?? ''
      ..addListener(_inList.typed);
    // Left with something typed and not chosen: what is typed is the
    // fandom; left empty: any fandom.
    _focus
      ..addListener(() {
        _inList.focused(has: _focus.hasFocus);
        if (_focus.hasFocus) return;
        final typed = _typed.text.trim();
        if (typed != (widget.chosen ?? '')) {
          widget.onChosen(typed.isEmpty ? null : typed);
        }
      })
      ..onKeyEvent = (_, event) => _inList.key(event);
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
    _inList.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final discover = context.watch<Discover>();
    final hoard = context.watch<Hoard>();
    final all = discover.fandoms;
    final mine = {for (final name in hoard.fandoms) fandomKey(name)};
    return _ToldHere(
      child: RawAutocomplete<Fandom>(
        textEditingController: _typed,
        focusNode: _focus,
        displayStringForOption: (fandom) => fandom.fandom,
        optionsBuilder: (typed) {
          final want = fold(typed.text);
          final found = [
            if (want.isEmpty || typed.text == widget.chosen)
              // The reader's own, most fics first.
              ...all.where((fandom) => mine.contains(fandom.key)).take(8)
            else
              ...all
                  .where(
                    (fandom) =>
                        fold(fandom.fandom).contains(want) ||
                        fandom.key.contains(want),
                  )
                  .take(8),
          ];
          _none.offers(context, found.length, typing: _focus.hasFocus);
          return found;
        },
        onSelected: (fandom) {
          widget.onChosen(fandom.fandom);
          _focus.unfocus();
        },
        // (Named for a screen reader by the title over it, as for the
        // eye.)
        fieldViewBuilder: (context, controller, focus, submit) => Semantics(
          label: words.filterFandom,
          hint: keyboardThere ? words.filterOfferedKeys : null,
          child: TextField(
            autofillHints: notFilledIn,
            key: _field,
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
          inList: _inList,
          heading: fold(_typed.text).isEmpty ? words.filterYourFandoms : null,
          options: [
            for (final fandom in options)
              (
                () => choose(fandom),
                words.browseFandomCount(fandom.fandom, fandom.works),
              ),
          ],
        ),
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

class _NamesBoxState extends State<_NamesBox> with _KeyboardWatched {
  final _typed = TextEditingController();
  final _focus = FocusNode();
  final GlobalKey _field = GlobalKey();
  final _none = _NoneLeft();
  int _asked = 0;

  // (Enter takes what is typed, until an arrow has gone into the list:
  // from then one of the names is lit, and Enter takes that.)
  late final _inList = _InList(_field, fromTheStart: false);

  /// True when Enter took a name from the list: what is typed is then
  /// not taken as well.
  bool _took = false;

  @override
  void initState() {
    super.initState();
    _roomBelow(context, _focus);
    _typed.addListener(_inList.typed);
    _focus
      ..addListener(() => _inList.focused(has: _focus.hasFocus))
      ..onKeyEvent = (_, event) => _inList.key(event);
  }

  @override
  void dispose() {
    _typed.dispose();
    _focus.dispose();
    _inList.dispose();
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
        _ToldHere(
          child: RawAutocomplete<CatalogueName>(
            textEditingController: _typed,
            focusNode: _focus,
            displayStringForOption: (name) => name.name,
            optionsBuilder: (typed) async {
              final asked = ++_asked;
              final offered = await discover.names(
                widget.kind,
                fandom: widget.fandom,
                typed: typed.text,
              );
              final left = [
                for (final name in offered)
                  if (!widget.chosen.any(
                    (each) => fold(each) == fold(name.name),
                  ))
                    name,
              ];
              // (Unless more has been typed since: that answer says.)
              if (mounted && asked == _asked) {
                _none.offers(
                  this.context,
                  left.length,
                  typing: _focus.hasFocus,
                );
              }
              return left;
            },
            onSelected: (name) {
              _took = true;
              _add(name.name);
            },
            // (Named for a screen reader by the title over it, as it is
            // for the eye: "Type a name" says nothing of which box this
            // is.)
            fieldViewBuilder: (context, controller, focus, submit) => Semantics(
              label: widget.name,
              hint: keyboardThere ? words.filterOfferedKeys : null,
              child: TextField(
                autofillHints: notFilledIn,
                key: _field,
                controller: controller,
                focusNode: focus,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                // Enter takes the name the arrows are on; with none
                // lit, what is typed.
                onSubmitted: (typed) {
                  _took = false;
                  if (_inList.value) submit();
                  if (!_took) _add(typed);
                },
                decoration: InputDecoration(hintText: words.filterTypeName),
              ),
            ),
            optionsViewBuilder: (context, choose, options) => _Offered(
              inList: _inList,
              options: [
                for (final name in options)
                  (
                    () => choose(name),
                    words.browseFandomCount(name.name, name.works),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// What a box offers, under it. While the keyboard is in the list, the
/// one Enter takes is lit, and said to a screen reader as the arrows move
/// it.
class _Offered extends StatelessWidget {
  const new({required this.options, required this.inList, this.heading});

  final String? heading;
  final List<(VoidCallback, String)> options;
  final _InList inList;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = HoardColors.of(context);
    final heading = this.heading;
    final on = AutocompleteHighlightedOption.of(context);
    return Align(
      alignment: Alignment.topLeft,
      child: ValueListenableBuilder(
        valueListenable: inList,
        builder: (context, inList, _) {
          final lit = inList ? on : null;
          return _OffersTold(
            options: [for (final (_, name) in options) name],
            lit: lit,
            child: Material(
              elevation: 4,
              color: theme.colorScheme.surfaceContainerHigh,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: colors.edge),
                borderRadius: BorderRadius.circular(10),
              ),
              // (What is lit is filled to the list's edge, and its corners
              // are round. Cut here, inside the list's own line, which is
              // drawn as it always was.)
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxHeight: 320,
                    maxWidth: 420,
                  ),
                  child: _Rows(
                    padding: const EdgeInsets.symmetric(vertical: 4),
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
                      for (final (index, (choose, name)) in options.indexed)
                        _Option(
                          lit: index == lit,
                          title: Text(name),
                          onTap: choose,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Whether the keyboard is in the list under a box: one of what is
/// offered is then lit, the arrows move through them, and Enter takes the
/// one that is lit. A finger on glass is never in it: nothing is lit for
/// a finger, which presses what it wants.
///
/// The list's own keys (the framework's) hold the first as lit from the
/// moment there is a list, whoever is looking, and the first arrow goes
/// on to the second. So the first arrow is taken here, and lights the
/// first.
class _InList extends ValueNotifier<bool> {
  new(this._field, {required this.fromTheStart}) : super(false);

  /// The box itself, under the list's own keys.
  final GlobalKey _field;

  /// True for a box where Enter takes the first thing offered from the
  /// start: the keyboard is in its list as soon as it is in the box.
  /// False for one where Enter takes what is typed: there an arrow goes
  /// into the list, and typing comes out of it.
  final bool fromTheStart;

  static bool get _onKeyboard =>
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  /// The box has the keyboard, or has lost it.
  void focused({required bool has}) =>
      value = has && fromTheStart && _onKeyboard;

  /// Typed into: another list. Its first is the one lit, or none is.
  void typed() {
    if (!fromTheStart) {
      value = false;
    } else if (value) {
      _first();
    }
  }

  /// A key pressed in the box.
  KeyEventResult key(KeyEvent event) {
    // (Not a key of the keyboard on the glass, which some of those send
    // as if they had been pressed: that is no keyboard to walk with.)
    if (event is KeyUpEvent || value || !_onKeyboard) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      // (Nothing is offered: the arrow is the box's own.)
      if (!_first()) return KeyEventResult.ignored;
      value = true;
      return KeyEventResult.handled;
    }
    if (fromTheStart) value = true;
    return KeyEventResult.ignored;
  }

  /// Has the list hold its first as the lit one; false when there is no
  /// list to.
  bool _first() {
    final field = _field.currentContext;
    if (field == null) return false;
    const first = AutocompleteFirstOptionIntent();
    final action = Actions.maybeFind<AutocompleteFirstOptionIntent>(field);
    if (action == null || !action.isEnabled(first)) return false;
    Actions.invoke(field, first);
    return true;
  }
}

/// The rows of a list under a box, which scrolls when it is taller than
/// its room. All of them are there, in sight or not (there are never
/// many): the one the keyboard is on can then always be brought into
/// sight, wherever in the list it is.
class _Rows extends StatelessWidget {
  const new({required this.children, this.padding = EdgeInsets.zero});

  final EdgeInsets padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    // (Not the page's own scrolling, which a key or the top of the
    // screen moves.)
    primary: false,
    padding: padding,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// A list under a box, as a screen reader has it: a thing of its own that
/// says how many it offers, when it comes and when that changes; and,
/// while the keyboard is on one of them, which one that is and where in
/// the list. Each thing offered is told after it, by itself.
class _OffersTold extends StatelessWidget {
  const new({required this.options, required this.lit, required this.child});

  /// Each thing offered, as it is said.
  final List<String> options;

  /// The one the keyboard is on; null while it is on none.
  final int? lit;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final lit = this.lit;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      liveRegion: true,
      label: lit == null || lit >= options.length
          ? words.filterOffered(options.length)
          : words.filterOfferedLit(options[lit], lit + 1, options.length),
      child: child,
    );
  }
}

/// One thing a box offers. The one the keyboard is on is drawn as what is
/// chosen is everywhere in the app, and kept in sight as the arrows move
/// it up and down the list.
class _Option extends StatefulWidget {
  const new({
    required this.lit,
    required this.title,
    required this.onTap,
    this.page = false,
  });

  final bool lit;
  final Widget title;
  final VoidCallback onTap;

  /// True when the list is part of the page, which then scrolls with it.
  /// A list laid over the page is put where all of it is in sight, and
  /// only scrolls itself.
  final bool page;

  @override
  State<_Option> createState() => _OptionState();
}

class _OptionState extends State<_Option> {
  @override
  void didUpdateWidget(_Option old) {
    super.didUpdateWidget(old);
    if (!widget.lit || old.lit) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final row = context.findRenderObject();
      if (row == null) return;
      // Its foot, then its head: whichever is out of sight comes in.
      for (final policy in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        unawaited(
          widget.page
              ? Scrollable.ensureVisible(context, alignmentPolicy: policy)
              : Scrollable.of(context).position
                    .ensureVisible(row, alignmentPolicy: policy),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = HoardColors.of(context);
    return ListTile(
      dense: true,
      selected: widget.lit,
      selectedTileColor: colors.chosen,
      selectedColor: colors.onChosen,
      title: widget.title,
      onTap: widget.onTap,
    );
  }
}

/// Whether the reader has a keyboard to press keys on: someone who has is
/// told which keys a box's list takes, and a finger on glass is told no
/// keys. A desk has one; a phone has one while its keys are being pressed.
/// Built again when that changes.
mixin _KeyboardWatched<T extends StatefulWidget> on State<T> {
  bool get keyboardThere => switch (defaultTargetPlatform) {
    TargetPlatform.linux ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => true,
    TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia =>
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional,
  };

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_handed);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_handed);
    super.dispose();
  }

  void _handed(FocusHighlightMode _) {
    if (mounted) setState(() {});
  }
}

/// Says to a screen reader that a box has nothing left to offer: a list
/// that was there and has gone says nothing by going. Only while the
/// reader is typing in the box: a list they put away themselves, or left
/// behind, is no news to them.
class _NoneLeft {
  bool _some = false;

  /// What the box offers now: [count] things, to a reader who is [typing]
  /// in it or is not.
  void offers(BuildContext context, int count, {required bool typing}) {
    final gone = _some && count == 0 && typing;
    _some = count > 0 && typing;
    if (!gone || !MediaQuery.supportsAnnounceOf(context)) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        AppLocalizations.of(context).filterOfferedNone,
        Directionality.of(context),
      ),
    );
  }
}

/// What a box offers is told by its list, here: the framework's own words
/// for it ("Search results found"), which say neither how many nor which,
/// are not said as well.
class _ToldHere extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(supportsAnnounce: false),
    child: child,
  );
}
