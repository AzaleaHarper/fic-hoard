import 'dart:math' as math;

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/key_scroll.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/main_part.dart';
import 'package:fic_hoard/presentation/shared/section.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// What the server keeps about the reader, and what it never does: for
/// someone signed in, as a part of Account.
class PrivacyPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return PlaceBody(
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => context.go('/account'),
            icon: const Icon(Icons.arrow_back),
            label: Text(words.importBack),
          ),
        ),
        const PrivacyText(),
      ],
    );
  }
}

/// The same, for someone deciding whether to make an account: reached
/// from the sign-in screen, which is still under it as it was left.
class FrontPrivacyPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return Title(
      title: words.pageTitle(words.privacyTitle),
      color: Theme.of(context).colorScheme.primary,
      child: _page(context, words),
    );
  }

  Widget _page(BuildContext context, AppLocalizations words) {
    return Scaffold(
      body: SafeArea(
        child: MainPart(
          child: LayoutBuilder(
            builder: (context, box) => KeyScrolled(
              // All of it built, however far it is from the screen (not a
              // list, which builds what is near): there are two things to
              // stop on here, one at each end, and Tab at the one has to
              // find the other still there.
              builder: (context, scroll) => SingleChildScrollView(
                controller: scroll,
                padding: EdgeInsets.symmetric(
                  horizontal: math.max(16, (box.maxWidth - placeColumn) / 2),
                  vertical: 18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        // Opened by its own address, there is no sign-in screen
                        // under it to go back to: the app goes to one.
                        onPressed: () =>
                            context.canPop() ? context.pop() : context.go('/'),
                        icon: const Icon(Icons.arrow_back),
                        label: Text(words.privacyBackToSignIn),
                      ),
                    ),
                    // It stands alone here: its name is the page's first
                    // heading, not one under the app's name.
                    const HeadingsFrom(level: 1, child: PrivacyText()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The privacy page's words.
class PrivacyText extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final contact = context.watch<Session>().health?.contact;
    // An address that can be opened is; anything else is only said.
    final address = contact == null ? null : Uri.tryParse(contact);
    final opens =
        address != null &&
        (address.isScheme('https') || address.isScheme('mailto'));

    // (What is kept and what is said of it are told together.)
    Widget item(String label, String text) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Quiet(text),
          ],
        ),
      ),
    );

    return InPieces(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeading(
            2,
            child: Text(
              words.privacyTitle,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 8),
          Text(words.privacyIntro),
          const SizedBox(height: 12),
          Section(
            title: words.privacyKept,
            children: [
              item(words.privacyKeptAccount, words.privacyKeptAccountText),
              item(words.privacyKeptInvites, words.privacyKeptInvitesText),
              item(words.privacyKeptHoard, words.privacyKeptHoardText),
              item(words.privacyKeptLog, words.privacyKeptLogText),
              item(words.privacyKeptSteering, words.privacyKeptSteeringText),
              item(words.privacyKeptSearches, words.privacyKeptSearchesText),
              item(words.privacyKeptTokens, words.privacyKeptTokensText),
            ],
          ),
          Section(
            title: words.privacyNever,
            children: [
              item(words.privacyNeverText, words.privacyNeverTextText),
              item(
                words.privacyNeverPasswords,
                words.privacyNeverPasswordsText,
              ),
              item(words.privacyNeverTracking, words.privacyNeverTrackingText),
            ],
          ),
          Section(
            title: words.privacyWho,
            children: [
              Text(words.privacyWhoText),
              const SizedBox(height: 8),
              Text(words.privacySmallServer),
            ],
          ),
          Section(
            title: words.privacyChecks,
            children: [
              Text(words.privacyChecksAsks),
              const SizedBox(height: 8),
              Text(words.privacyChecksServer),
              const SizedBox(height: 8),
              Text(words.privacyChecksPhone),
            ],
          ),
          Section(
            title: words.privacyRunners,
            children: [
              Text(words.privacyRunnersText),
              const SizedBox(height: 8),
              Text(words.privacyRunnersTrust),
            ],
          ),
          Section(
            title: words.privacyControls,
            children: [Text(words.privacyControlsText)],
          ),
          if (contact != null)
            Section(
              title: words.privacyContact,
              children: [
                Text(
                  words.privacyContactText(
                    contact.replaceFirst(RegExp('^mailto:'), ''),
                  ),
                ),
                if (opens)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutsideLink(
                      address,
                      builder: (context, open) => TextButton.icon(
                        onPressed: open,
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: Text(words.privacyContactOpen),
                      ),
                    ),
                  ),
              ],
            ),
          Quiet(words.privacyFoot),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
