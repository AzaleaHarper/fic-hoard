import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/key_scroll.dart';
import 'package:fic_hoard/presentation/shared/main_part.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:material_ui/material_ui.dart';

/// The frame of every screen shown before the reader is in: the app's name,
/// a line about it, and whatever the screen is for, in one narrow column.
class FrontPage extends StatelessWidget {
  const new({required this.children, this.page, super.key});

  final List<Widget> children;

  /// What this screen is, for the browser's tab and a screen reader's
  /// "which page is this": "Sign in". Null: the app's name alone.
  final String? page;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Title(
      title: switch (page) {
        final page? => words.pageTitle(page),
        null => words.appName,
      },
      color: theme.colorScheme.primary,
      child: _page(context, words, theme),
    );
  }

  Widget _page(BuildContext context, AppLocalizations words, ThemeData theme) {
    return Scaffold(
      body: SafeArea(
        // All of it: there are no places here yet to jump past.
        child: MainPart(
          child: Center(
            child: KeyScrolled(
              builder: (context, scroll) => SingleChildScrollView(
                controller: scroll,
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          // Decoration: the name under it says what this is.
                          child: Image.asset(
                            'assets/icon.png',
                            width: 96,
                            height: 96,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ScreenHeading(
                        1,
                        child: Text(
                          words.appName,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        words.startTagline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: HoardColors.of(context).muted,
                        ),
                      ),
                      ...children,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A sentence about something that went wrong, said beside what it is
/// about and announced to a screen reader when it appears.
class Problem extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SaidAsItChanges(
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}

/// A quieter line: an explanation, not a heading and not a problem.
class Quiet extends StatelessWidget {
  const new(this.text, {this.center = false, super.key});

  final String text;
  final bool center;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: center ? TextAlign.center : null,
    style: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: HoardColors.of(context).muted),
  );
}
