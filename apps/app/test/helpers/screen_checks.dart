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
///   - a picture of the app's own that is neither described to a screen
///     reader nor kept from it as decoration;
///   - the bar of places (Home, Discover, Hoard, Account) not wholly on
///     the screen.
///
/// Empty when nothing is.
List<String> wrongOnScreen(WidgetTester tester) {
  final wrong = <String>[];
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
