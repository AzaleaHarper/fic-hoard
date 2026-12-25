import 'dart:ui' show CheckedState, Tristate;

import 'package:fic_hoard/presentation/reader/link_stops.dart';
import 'package:fic_hoard/presentation/shared/chip_button.dart';
import 'package:fic_hoard/presentation/shared/contrast.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// What is wrong with the screen that is showing, of the kinds a reader
/// would see and the accessibility guidelines do not look for:
///
///   - words that are a value's name, not something meant to be read
///     ("null", "NaN", "Instance of …");
///   - words that do not fit the button, chip or tab they are on (cut
///     short, or drawn past its edge);
///   - what is chosen in a list of choices cut short, where its name is a
///     short one (an order, a shelf: a fandom's name can be any length,
///     and one too long for its place is cut on purpose);
///   - something to press called, to a screen reader, by a name without
///     the words that are on it (speaking to the phone, "tap Remove
///     token" finds nothing called "Remove the token Kobo");
///   - a picture of the app's own that is neither described to a screen
///     reader nor kept from it as decoration;
///   - the bar of places (Home, Discover, Hoard, Account) not wholly on
///     the screen;
///   - a badge's count drawn too faintly on it to read (under 4.5:1: the
///     guidelines' own check does not look at badges);
///   - a chip that is chosen and not drawn as the app draws what is
///     chosen: filled with the scheme's own green (not a colour of its
///     own, nor of the other scheme), its words readable on it (4.5:1),
///     standing out from what it is on (3:1); and a chip that is not
///     chosen, filled as if it were;
///   - a dialog that does not stand apart from the page dimmed behind it:
///     neither its surface (1.5:1) nor an edge (3:1) sets it apart;
///   - a box to type into that is no name and no password, handed to
///     whatever fills in forms (the phone's password manager, a browser),
///     and one that is for a name or a password outside a form that is
///     done with once it has been used;
///   - a chip that is only ever pressed, told as the framework tells a
///     chip (to a browser every chip is a tick box, ticked or not: this
///     one is never ticked);
///   - in what a screen reader is told: a box to type into named only by
///     its hint ("Type a name"), which is gone once something is typed,
///     and which says nothing of what the box is for; a progress bar, a
///     slider, a
///     picture, a switch or a tick box with other things inside it (a
///     browser tells a screen reader of nothing inside one), and something
///     to press inside something else to press (pressing the one is
///     pressing the other; no screen reader says which is meant); a
///     heading told with what stands beside it folded into it (a heading
///     a whole part of the screen long), one with things inside it that
///     are not its own words, and words told before the heading they are
///     under; words told before something they are drawn under (words that
///     are no thing of their own are the name of what holds them, told
///     before all that is in it: the titles of a form's parts, in one
///     breath, and then every box and button with no title); something
///     told as a button or a link with no way to press it (its name put in
///     place of all it says, its press with the rest); and somewhere the
///     keyboard stops that a screen reader is not told it can be, or that
///     has no name (Tab moves on and nothing is said); and something on a
///     card told before the card's title (the framework tells a card by
///     where things lie on it, column by column: a fic's squares, what is
///     new on it and a button at its edge came before the title that says
///     which fic they are of); and the same name on things to press on
///     two cards (someone going from button to button is told which card
///     each is of by its name alone).
///
/// Empty when nothing is.
List<String> wrongOnScreen(WidgetTester tester) {
  final wrong = <String>[..._wrongAsTold(tester)];
  final screen =
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;

  for (final element in find.byType(RichText).evaluate()) {
    final said = (element.widget as RichText).text.toPlainText().trim();
    if (_stray.hasMatch(said)) wrong.add('stray words: "${_start(said)}"');
  }

  for (final button
      in find.byWidgetPredicate(_isPressedForItsWords).evaluate()) {
    final box = button.renderObject;
    if (box is! RenderBox || !box.hasSize) continue;
    final edge = (box.localToGlobal(Offset.zero) & box.size).inflate(1);
    void look(Element element) {
      final words = element.renderObject;
      if (element.widget is RichText && words is RenderParagraph) {
        final said = _start(words.text.toPlainText());
        final at = words.localToGlobal(Offset.zero) & words.size;
        if (_cutShort(words)) {
          wrong.add(
            'words cut short on a ${button.widget.runtimeType}: "$said"',
          );
        } else if (edge.expandToInclude(at) != edge) {
          wrong.add(
            'words past the edge of a ${button.widget.runtimeType}: "$said" '
            '(${at.width.round()} wide in ${edge.width.round()})',
          );
        }
      }
      element.visitChildren(look);
    }

    button.visitChildren(look);
  }

  // What something to press is called to a screen reader, without the
  // words that are on it: someone who speaks to their phone ("tap Remove
  // token") says the words they see, and a name without them is not found.
  for (final button
      in find.byWidgetPredicate(_isPressedForItsWords).evaluate()) {
    void look(Element element) {
      final words = element.widget;
      if (words is Text) {
        final shown = words.data?.trim() ?? '';
        final told = words.semanticsLabel;
        if (shown.isNotEmpty &&
            told != null &&
            !told.toLowerCase().contains(shown.toLowerCase())) {
          wrong.add(
            'a ${button.widget.runtimeType} that says "$shown" is called '
            '"$told", without those words',
          );
        }
      }
      element.visitChildren(look);
    }

    button.visitChildren(look);
  }

  final chosen = find.descendant(
    of: find.byWidgetPredicate((widget) => widget is DropdownButton),
    matching: find.byType(RichText),
  );
  for (final element in chosen.evaluate()) {
    final words = element.renderObject;
    if (words is! RenderParagraph || !words.hasSize) continue;
    final said = words.text.toPlainText();
    if (said.length <= _shortName && _cutShort(words)) {
      wrong.add('a choice cut short: "$said"');
    }
  }

  for (final element in find.byType(Image).evaluate()) {
    final picture = element.widget as Image;
    final from = picture.image;
    if (from is AssetImage &&
        !picture.excludeFromSemantics &&
        (picture.semanticLabel ?? '').isEmpty) {
      wrong.add('a picture nothing describes: ${from.assetName}');
    }
  }

  for (final element in find.byType(Badge).evaluate()) {
    final badge = element.widget as Badge;
    if (badge.label == null || !badge.isLabelVisible) continue;
    final theme = Theme.of(element);
    final ground =
        badge.backgroundColor ??
        theme.badgeTheme.backgroundColor ??
        theme.colorScheme.error;
    final ink =
        badge.textColor ??
        theme.badgeTheme.textColor ??
        theme.colorScheme.onError;
    final ratio = contrast(ink, ground);
    if (ratio < 4.5) {
      wrong.add('a badge too faint to read: ${ratio.toStringAsFixed(2)}:1');
    }
  }

  for (final element in find.byType(RawChip).evaluate()) {
    final colors = Theme.of(element).extension<HoardColors>();
    final fill = _chipFill(element);
    if (colors == null || fill == null) continue;
    final chip = element.widget as RawChip;
    final named = _chipWords(element);
    if (!chip.selected) {
      if (fill == colors.chosen) {
        wrong.add('a chip not chosen, filled as if it were: "$named"');
      }
      continue;
    }
    if (fill != colors.chosen) {
      wrong.add(
        'a chosen chip not filled with the chosen colour: "$named" '
        '(${_hex(fill)}, not ${_hex(colors.chosen)})',
      );
      continue;
    }
    for (final ink in _chipInks(element)) {
      final ratio = contrast(ink, fill);
      if (ratio < 4.5) {
        wrong.add(
          'words on a chosen chip too faint to read: "$named" '
          '(${ratio.toStringAsFixed(2)}:1)',
        );
      }
    }
    final ground = _groundOf(element);
    final apart = contrast(fill, ground);
    if (apart < 3) {
      wrong.add(
        'a chosen chip that does not stand out from what it is on: '
        '"$named" (${apart.toStringAsFixed(2)}:1)',
      );
    }
  }

  for (final element in find.byType(Dialog).evaluate()) {
    final surface = find
        .descendant(
          of: find.byElementPredicate((each) => each == element),
          matching: find.byType(Material),
        )
        .evaluate()
        .firstOrNull
        ?.widget;
    if (surface is! Material || surface.color == null) continue;
    final dimmed = Color.alphaBlend(
      Colors.black54,
      Theme.of(element).scaffoldBackgroundColor,
    );
    final side = switch (surface.shape) {
      final OutlinedBorder shape when shape.side.style != BorderStyle.none =>
        shape.side.color,
      _ => null,
    };
    final apart = contrast(surface.color!, dimmed);
    if (apart < 1.5 && (side == null || contrast(side, dimmed) < 3)) {
      wrong.add(
        'a dialog that does not stand apart from the page: '
        '${apart.toStringAsFixed(2)}:1, no edge that shows',
      );
    }
  }

  // A box to type into is handed, as the framework makes it, to whatever
  // fills in forms. On a phone the password manager is asked about a
  // search or a note, and given what is typed there. In a browser the
  // framework leaves a form of its own in the page for every such box
  // that was typed in: a "Submit" and a copy of the box, for a screen
  // reader to find at the top of the page. Only a name and a password
  // are to be filled in, and those in a form that is done with when they
  // have been used (what is left of it goes from the page then).
  for (final element in find.byType(EditableText).evaluate()) {
    final hints = (element.widget as EditableText).autofillHints;
    if (hints == null) continue;
    final field = element.findAncestorWidgetOfExactType<TextField>();
    final name =
        field?.decoration?.labelText ?? field?.decoration?.hintText ?? '';
    if (hints.isEmpty) {
      wrong.add(
        'a box that is no name and no password is given to what fills in '
        'forms: "$name"',
      );
    } else if (element.findAncestorWidgetOfExactType<AutofillGroup>() == null) {
      wrong.add(
        'a box that is filled in for the reader is in no form that is done '
        'with: "$name"',
      );
    }
  }

  // The framework tells every chip to a browser as a tick box, ticked or
  // not: what it tells a phone as "selected" it tells a browser as
  // "checked". For a chip that is chosen or not, that is what it is. One
  // that is only ever pressed is a tick box that is never ticked, which
  // goes somewhere when it is pressed: a button drawn as a chip
  // (`ChipButton`) tells it by its own word. (None of this is in what a
  // test here is told, which is what a phone is told: the check is of how
  // the chip is built.)
  for (final element in find.byType(RawChip).evaluate()) {
    final chip = element.widget as RawChip;
    if (chip.onPressed == null) continue;
    if (element.findAncestorWidgetOfExactType<ChipButton>() != null) continue;
    final label = chip.label;
    wrong.add(
      'a chip that is only pressed is a tick box to a screen reader in a '
      'browser: "${label is Text ? label.data : ''}"',
    );
  }

  for (final bar in find.byKey(const Key('places')).evaluate()) {
    final box = bar.renderObject;
    if (box is! RenderBox || !box.hasSize) continue;
    final at = box.localToGlobal(Offset.zero) & box.size;
    if (screen.inflate(1).expandToInclude(at) != screen.inflate(1)) {
      wrong.add(
        'the bar of places is not wholly on the screen: $at of $screen',
      );
    }
  }
  return wrong;
}

/// A value's own name where words were meant: all there is to a piece of
/// text, or in the middle of one.
final _stray = RegExp(
  r"^(null|undefined|false|true|NaN)$|\b(null|undefined|NaN)\b|Instance of '",
);

/// The longest name a choice can have and still be one that must always
/// be shown whole ("In progress only").
const _shortName = 20;

/// True when [words] are not all there: they ran out of room.
bool _cutShort(RenderParagraph words) =>
    words.didExceedMaxLines ||
    (words.overflow == TextOverflow.ellipsis &&
        words.getMaxIntrinsicWidth(double.infinity) > words.size.width + 0.5);

String _start(String said) =>
    said.length > 40 ? '${said.substring(0, 40)}…' : said;

bool _isPressedForItsWords(Widget widget) =>
    widget is ButtonStyleButton ||
    widget is RawChip ||
    widget is Tab ||
    widget is NavigationDestination ||
    widget is NavigationRailDestination;

/// What is wrong in what a screen reader is told of the screen.
List<String> _wrongAsTold(WidgetTester tester) {
  final wrong = <String>[];
  if (!tester.binding.semanticsEnabled) return wrong;
  for (final element in find.byType(TextField).evaluate()) {
    final typed = find.descendant(
      of: find.byElementPredicate((each) => each == element),
      matching: find.byType(EditableText),
    );
    if (typed.evaluate().isEmpty) continue;
    final data = tester.getSemantics(typed.first).getSemanticsData();
    if (data.flagsCollection.isHidden || !data.flagsCollection.isTextField) {
      continue;
    }
    final hint = (element.widget as TextField).decoration?.hintText ?? '';
    final name = data.label.replaceFirst(hint, '').trim();
    if (name.isEmpty) {
      wrong.add('a box named only by its hint: "${_start(hint)}"');
    }
  }
  bool isHeading(SemanticsData data) =>
      data.flagsCollection.isHeader || data.headingLevel > 0;
  String bare(String said) => said.replaceAll(RegExp(r'\s+'), '');
  String plain(String said) => said.replaceAll(RegExp(r'\s+'), ' ').trim();
  for (final element
      in find
          .byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                ((widget.properties.header ?? false) ||
                    widget.properties.headingLevel != null),
          )
          .evaluate()) {
    final heading = find.byElementPredicate((each) => each == element);
    final box = element.renderObject;
    // (What comes up over a heading, as words do for a pointer resting on
    // it, is under it as widgets go and is not drawn in it.)
    bool drawnIn(RenderObject? it) {
      for (var up = it; up != null; up = up.parent) {
        if (up == box) return true;
      }
      return false;
    }

    final own = plain(
      [
        for (final words
            in find
                .descendant(of: heading, matching: find.byType(RichText))
                .evaluate())
          if (drawnIn(words.renderObject))
            (words.widget as RichText).text.toPlainText(),
      ].join(' '),
    );
    if (own.isEmpty) continue;
    final node = tester.getSemantics(heading);
    final data = node.getSemanticsData();
    if (data.flagsCollection.isHidden) continue;
    final inside = <SemanticsNode>[];
    node.visitChildren((each) {
      inside.add(each);
      return true;
    });
    // (Words with a link among them, or a name that is a link, are told
    // in pieces: the pieces are the heading's words.)
    final told = data.label.isEmpty
        ? [for (final each in inside) each.getSemanticsData().label].join(' ')
        : data.label;
    bool ofItsOwn(SemanticsNode piece) => find
        .descendant(
          of: heading,
          matching: find.byElementPredicate(
            (each) =>
                each is RenderObjectElement &&
                each.renderObject.debugSemantics == piece,
          ),
        )
        .evaluate()
        .isNotEmpty;
    if (bare(told) != bare(own)) {
      wrong.add(
        'a heading told with more than its own words: "${_start(own)}" as '
        '"${_start(plain(told))}"',
      );
    } else if (!inside.every(ofItsOwn)) {
      wrong.add('a heading with other things inside it: "${_start(own)}"');
    }
  }

  String named(SemanticsData data) {
    final name = [
      data.label,
      data.value,
      data.tooltip,
    ].where((part) => part.isNotEmpty).join(' ').replaceAll('\n', ' ');
    return '"${_start(name)}"';
  }

  // Words that are not a thing of their own are told as the name of what
  // holds them: before everything in it, wherever in it they are drawn.
  for (final element in find.byType(RichText).evaluate()) {
    final words = element.renderObject;
    if (words is! RenderParagraph || !words.hasSize) continue;
    final said = plain(words.text.toPlainText());
    if (said.isEmpty) continue;
    RenderObject? around = words;
    var kept = false;
    while (around != null && around.debugSemantics == null) {
      if (around is RenderExcludeSemantics && around.excluding) kept = true;
      around = around.parent;
    }
    final holder = around?.debugSemantics;
    // (Words that are a thing of their own are told in their own place,
    // and words kept from a screen reader are not told.)
    if (kept || around == null || around == words || holder == null) continue;
    final data = holder.getSemanticsData();
    if (data.flagsCollection.isHidden ||
        isHeading(data) ||
        holder.mergeAllDescendantsIntoThisNode ||
        !holder.hasChildren ||
        !plain(data.label).contains(said)) {
      continue;
    }
    final at = MatrixUtils.transformRect(
      words.getTransformTo(around),
      Offset.zero & words.size,
    );
    // The nearest thing they are drawn under, of all that is told after
    // the name. (A heading they are under is found above, as that.)
    SemanticsData? over;
    var nearest = double.negativeInfinity;
    void under(SemanticsNode node, Matrix4 from) {
      node.visitChildren((inside) {
        final its = inside.getSemanticsData();
        if (its.flagsCollection.isHidden) return true;
        final transform = inside.transform;
        final to = transform == null ? from : from.multiplied(transform);
        final bottom = MatrixUtils.transformRect(to, inside.rect).bottom;
        final told =
            its.label.isNotEmpty ||
            its.value.isNotEmpty ||
            its.tooltip.isNotEmpty;
        if (told && !isHeading(its) && bottom <= at.top + 0.5) {
          if (bottom > nearest) {
            nearest = bottom;
            over = its;
          }
        }
        if (!inside.mergeAllDescendantsIntoThisNode) under(inside, to);
        return true;
      });
    }

    under(holder, Matrix4.identity());
    final found = over;
    if (found != null) {
      wrong.add(
        'words told before what they are drawn under: "${_start(said)}" '
        'under ${named(found)}',
      );
    }
  }

  void look(SemanticsNode node, SemanticsData? pressedAround) {
    final data = node.getSemanticsData();
    if (data.flagsCollection.isHidden) return;
    final alone = _holdsNothing(data);
    // (What is folded into the thing itself is part of it, not inside it.)
    final holds = !node.mergeAllDescendantsIntoThisNode && node.hasChildren;
    if (alone != null && holds) {
      wrong.add('$alone with other things inside it: ${named(data)}');
    }
    if (!isHeading(data) &&
        data.role == SemanticsRole.none &&
        data.label.trim().isNotEmpty &&
        holds) {
      node.visitChildren((inside) {
        final under = inside.getSemanticsData();
        if (isHeading(under) && !under.flagsCollection.isHidden) {
          wrong.add(
            'words told before the heading they are under: '
            '"${_start(plain(data.label))}" over '
            '"${_start(plain(under.label))}"',
          );
        }
        return true;
      });
    }
    final pressed =
        data.hasAction(SemanticsAction.tap) &&
        !data.flagsCollection.isTextField;
    // (One that cannot be pressed now says so: that is not this.)
    if ((data.flagsCollection.isButton || data.flagsCollection.isLink) &&
        data.flagsCollection.isEnabled != Tristate.isFalse &&
        !pressed) {
      wrong.add(
        'told as something to press, with no way to press it: ${named(data)}',
      );
    }
    if (pressed && pressedAround != null) {
      wrong.add(
        'something to press inside something else to press: ${named(data)} '
        'inside ${named(pressedAround)}',
      );
    }
    if (!holds) return;
    node.visitChildren((inside) {
      look(inside, pressed ? data : pressedAround);
      return true;
    });
  }

  for (final view in tester.binding.renderViews) {
    final root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (root != null) look(root, null);
  }

  // A card with a title is told from its title on. Left to itself the
  // framework tells what lies on a card by where each thing lies, column
  // by column: of a fic's card its squares, what is new on it and a
  // button at its far edge, before the title that says which fic all of
  // it is about. Someone going from title to title hears them with the
  // fic before, and its "Mark as seen" with them.
  final pressedOn = <String, Set<String>>{};
  for (final card in find.byType(Card).evaluate()) {
    final holder = tester.getSemantics(
      find.byElementPredicate((each) => each == card),
    );
    // (What is told of this card, not of what may lie beside it under
    // the same holder.)
    final own = <SemanticsNode>{};
    void gather(Element inside) {
      if (inside is RenderObjectElement) {
        final node = inside.renderObject.debugSemantics;
        if (node != null) own.add(node);
      }
      inside.visitChildren(gather);
    }

    card.visitChildren(gather);
    String? before;
    String? title;
    void first(SemanticsNode node) {
      if (title != null) return;
      final data = node.getSemanticsData();
      if (data.flagsCollection.isHidden) return;
      if (own.contains(node) && node != holder) {
        if (isHeading(data)) {
          title = plain(data.label);
          return;
        }
        final said = plain(
          [data.label, data.tooltip].where((it) => it.isNotEmpty).join(' '),
        );
        if (said.isNotEmpty) before ??= said;
      }
      if (node.mergeAllDescendantsIntoThisNode) return;
      node
          .debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)
          .forEach(first);
    }

    first(holder);
    if (title != null && before != null) {
      wrong.add(
        'told before the title of its card: "${_start(before!)}" before '
        '"${_start(title!)}"',
      );
    }
    // Down a list every card has the same things to press. Someone who
    // goes from button to button, as a screen reader lets them, is told
    // which card each is of only by its name: the same name on two cards
    // (of two things: a fic can be listed twice) says nothing.
    if (title != null) {
      void pressed(SemanticsNode node) {
        final data = node.getSemanticsData();
        if (data.flagsCollection.isHidden) return;
        if (own.contains(node) &&
            data.hasAction(SemanticsAction.tap) &&
            !data.flagsCollection.isTextField) {
          final name = plain(
            [data.label, data.tooltip].where((it) => it.isNotEmpty).join(' '),
          );
          if (name.isNotEmpty) {
            final others = pressedOn.putIfAbsent(name, () => {});
            if (others.isNotEmpty && !others.contains(title)) {
              wrong.add(
                'the same name on things to press on two cards: '
                '"${_start(name)}" on "${_start(others.first)}" and on '
                '"${_start(title!)}"',
              );
            }
            others.add(title!);
          }
        }
        if (node.mergeAllDescendantsIntoThisNode) return;
        node.visitChildren((inside) {
          pressed(inside);
          return true;
        });
      }

      pressed(holder);
    }
  }

  // Where the keyboard stops, in what is in front (a dialog, or the screen
  // with none over it): each stop is told to a screen reader as somewhere
  // the keyboard can be, and by a name. Where it is not, Tab moves on and
  // nothing is said; in a browser the keyboard is, to the browser, still
  // where it was.
  final keyboard = tester.binding.focusManager;
  final front = keyboard.primaryFocus?.nearestScope ?? keyboard.rootScope;
  final screen =
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
  for (final stop in front.traversalDescendants) {
    final context = stop.context;
    if (stop is FocusScopeNode || context == null) continue;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) continue;
    if (!stop.rect.overlaps(screen)) continue;
    // (Words that can be selected take the keyboard themselves, to be gone
    // through with its arrows, and the framework gives that no place in
    // what a screen reader is told. A chapter is the one place where they
    // are a stop.)
    final selected = context.findAncestorWidgetOfExactType<SelectableRegion>();
    if (selected?.focusNode == stop) continue;
    // (Nor does it give one to a piece of a text: a link in a chapter is
    // told as a link, and not that it has the keyboard.)
    if (stop is LinkStop) continue;
    // What it is told as. A stop tells of itself (and what it says is told
    // where it is, or as part of what holds it), unless what is made a
    // stop says for itself where the keyboard is, as a slider does: that
    // is then the first thing told inside it.
    SemanticsNode? told;
    final watched = context.widget;
    if (watched is Focus && !watched.includeSemantics) {
      void inside(RenderObject each) {
        if (told != null) return;
        told = each.debugSemantics;
        if (told == null) each.visitChildren(inside);
      }

      inside(box);
    }
    var kept = false;
    for (RenderObject? at = box; told == null && at != null; at = at.parent) {
      if (at is RenderExcludeSemantics && at.excluding) kept = true;
      told = at.debugSemantics;
    }
    final data = told?.getSemanticsData();
    if (data != null && data.flagsCollection.isHidden) continue;
    if (data == null || data.flagsCollection.isFocused == Tristate.none) {
      // By the name it is told by, where it is told at all; by the words
      // drawn on it, where it is kept from a screen reader altogether.
      String? drawn;
      void words(RenderObject inside) {
        if (drawn != null) return;
        if (inside is RenderParagraph) {
          drawn = '"${_start(plain(inside.text.toPlainText()))}"';
        } else {
          inside.visitChildren(words);
        }
      }

      if (kept || data == null) words(box);
      wrong.add(
        'the keyboard can be where a screen reader is not told it can be: '
        '${drawn ?? (data == null ? 'something with no words' : named(data))}',
      );
    } else if (data.label.isEmpty &&
        data.value.isEmpty &&
        data.tooltip.isEmpty &&
        data.hint.isEmpty &&
        !data.flagsCollection.isTextField) {
      wrong.add(
        'the keyboard can be on something with no name '
        '(${stop.rect.width.round()} by ${stop.rect.height.round()})',
      );
    }
  }
  return wrong;
}

/// What [data] is, where it is a thing a browser takes to hold nothing
/// (it tells a screen reader of the thing, and of nothing inside it).
String? _holdsNothing(SemanticsData data) {
  final flags = data.flagsCollection;
  return switch (data.role) {
    SemanticsRole.progressBar ||
    SemanticsRole.loadingSpinner => 'a progress bar',
    SemanticsRole.slider => 'a slider',
    _ when flags.isSlider => 'a slider',
    _ when flags.isImage => 'a picture',
    _ when flags.isToggled != Tristate.none => 'a switch',
    _ when flags.isChecked != CheckedState.none => 'a tick box',
    _ => null,
  };
}

/// What a chip is filled with, as drawn: the colour of its own ink (the
/// first, which is the chip's; what is inside it comes after).
Color? _chipFill(Element chip) {
  Color? fill;
  void look(Element element) {
    if (fill != null) return;
    final widget = element.widget;
    if (widget is Ink && widget.decoration is ShapeDecoration) {
      fill = (widget.decoration! as ShapeDecoration).color;
      return;
    }
    element.visitChildren(look);
  }

  chip.visitChildren(look);
  return fill;
}

/// The words on a chip, for saying which chip is meant.
String _chipWords(Element chip) {
  final said = <String>[];
  void look(Element element) {
    final words = element.renderObject;
    if (element.widget is RichText && words is RenderParagraph) {
      said.add(words.text.toPlainText());
    }
    element.visitChildren(look);
  }

  chip.visitChildren(look);
  return _start(said.join(' ').trim());
}

/// The colours the words on a chip are drawn in, each part of them.
Iterable<Color> _chipInks(Element chip) {
  final inks = <Color>{};
  void look(Element element) {
    final words = element.renderObject;
    if (element.widget is RichText && words is RenderParagraph) {
      words.text.visitChildren((span) {
        if (span is TextSpan && (span.text ?? '').trim().isNotEmpty) {
          final ink = span.style?.color ?? words.text.style?.color;
          if (ink != null) inks.add(ink);
        }
        return true;
      });
      if (words.text.style?.color case final ink?) inks.add(ink);
    }
    element.visitChildren(look);
  }

  chip.visitChildren(look);
  return inks;
}

/// What something is drawn on: the nearest surface under it that has a
/// colour (a card, a dialog, the page).
Color _groundOf(Element element) {
  Color? ground;
  element.visitAncestorElements((above) {
    final widget = above.widget;
    if (widget is Material &&
        widget.type != MaterialType.transparency &&
        widget.color != null &&
        widget.color!.a == 1) {
      ground = widget.color;
      return false;
    }
    return true;
  });
  return ground ?? Theme.of(element).scaffoldBackgroundColor;
}

String _hex(Color colour) {
  final digits = colour.toARGB32().toRadixString(16).padLeft(8, '0');
  return '#${digits.substring(2).toUpperCase()}';
}
