import 'package:fic_hoard/domain/work/language.dart';
import 'package:material_ui/material_ui.dart';

/// A fic's own words, told to a screen reader in the language the fic is
/// written in ([language], as its site names it: "Русский", "Russian").
/// A screen reader reads words out in the voice of the language it is told
/// they are in, and otherwise in the voice of the app's own words, which
/// makes noise of another language.
///
/// Nothing drawn is changed. Where the language is the app's own, is not
/// known, or is not said, nothing told is changed either.
///
/// It goes around a whole thing told (some words, a heading, a button),
/// never inside one, between it and its name: the language is told of all
/// that is under this, and a name under it is a thing of its own.
class InItsLanguage extends StatelessWidget {
  const new({required this.language, required this.child, super.key});

  /// The language, as the fic's site names it. Null: the site does not say.
  final String? language;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final locale = languageToTell(context, language);
    if (locale == null) return child;
    return _Among(
      child: Semantics(localeForSubtree: locale, child: child),
    );
  }
}

/// The language to tell a fic's own words in, of [language] as the fic's
/// site names it. Null where none is to be told: it is the app's own, is
/// not known, or is not said.
///
/// For the words of a line that are things of their own to a screen reader
/// (a link in it, and the words either side of the link): those are not
/// told the language that is told around them ([InItsLanguage]), and are
/// given it with their own words (`TextSpan.locale`).
Locale? languageToTell(BuildContext context, String? language) {
  final tag = languageTag(language);
  if (tag == null) return null;
  // The language alone, without the country it is written in ("pt", of
  // "pt-BR"): a browser is handed the two in a form it does not know
  // ("pt_BR").
  final locale = Locale(tag.split('-').first);
  return locale.languageCode ==
          Localizations.maybeLocaleOf(context)?.languageCode
      ? null
      : locale;
}

/// The app's own words among a fic's ("Details", over something its writer
/// folded away): told in the app's language again. Anywhere else they are
/// as they were.
///
/// As [InItsLanguage], it goes around a whole thing told.
class InTheAppsLanguage extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final own = Localizations.maybeLocaleOf(context);
    if (own == null ||
        context.dependOnInheritedWidgetOfExactType<_Among>() == null) {
      return child;
    }
    return Semantics(localeForSubtree: Locale(own.languageCode), child: child);
  }
}

/// What is under this is among a fic's words, told in the fic's language.
class _Among extends InheritedWidget {
  const new({required super.child});

  @override
  bool updateShouldNotify(_Among old) => false;
}
