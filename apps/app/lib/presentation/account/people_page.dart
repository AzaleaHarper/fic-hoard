import 'dart:async';

import 'package:fic_hoard/application/account/my_account.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/fic_parts.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/visits.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Everyone on the server, for the people who run it: account facts only,
/// and what can be done about an account.
class PeoplePage extends StatefulWidget {
  const new({super.key});

  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> with Visits {
  // Kept while the reader is signed in: coming back shows the list as it
  // was at once, while it is asked for again.
  late final People _people = context.read<People>();

  @override
  String get path => '/account/people';

  @override
  void visited() => unawaited(_people.load());

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _people,
    builder: (context, _) {
      final words = AppLocalizations.of(context);
      final theme = Theme.of(context);
      final everyone = _people.everyone;
      final problem = _people.problem;
      final me = context.watch<Session>().account?.username;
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
          ScreenHeading(
            2,
            child: Text(
              words.peopleTitle,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 8),
          if (everyone == null && problem == null)
            Quiet(words.looking)
          else if (everyone == null) ...[
            Problem(words.peopleNotLoaded(failureText(words, problem!))),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: _people.loading ? null : _people.load,
                child: Text(words.unreachableRetry),
              ),
            ),
          ] else ...[
            Quiet(words.peopleCount(everyone.length)),
            const SizedBox(height: 12),
            for (final person in everyone)
              _PersonCard(
                person,
                people: _people,
                mine: person.username == me,
                key: ValueKey(person.username),
              ),
          ],
        ],
      );
    },
  );
}

class _PersonCard extends StatelessWidget {
  const new(this.person, {required this.people, required this.mine, super.key});

  final Person person;
  final People people;

  /// True for the account of whoever is looking.
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final folds = context.read<Folds>();
    final name = person.username;
    final fold = 'person $name';
    final danger = OutlinedButton.styleFrom(
      foregroundColor: theme.colorScheme.error,
      side: BorderSide(color: theme.colorScheme.error),
    );

    /// Asks, does, and says what came of it.
    Future<void> act(
      String question,
      String yes,
      Future<String> Function() action, {
      bool loses = false,
    }) async {
      final messenger = ScaffoldMessenger.of(context);
      final sure = await confirm(
        context,
        question: question,
        yes: yes,
        loses: loses,
      );
      if (!sure || !context.mounted) return;
      await attempt(context, () async {
        say(messenger, await action());
        return true;
      });
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        container: true,
        // Each thing on it by itself and in its order, the name first.
        // (The card is this one group, and not a second one inside it
        // that takes what is said on it for its own name.)
        explicitChildNodes: true,
        child: Card(
          semanticContainer: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ScreenHeading(
                      3,
                      child: Text(
                        name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (mine) Pill(words.personYou),
                    if (person.admin && !mine) Pill(words.personRuns),
                    if (person.suspended)
                      Pill(words.personSuspended, loud: true),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    words.personJoined(longDate(context, person.createdAt)),
                    if (person.lastActiveAt != null)
                      words.personLastActive(
                        longDate(context, person.lastActiveAt!),
                      )
                    else
                      words.personNotActive,
                    if (person.invitedBy != null)
                      words.personInvitedBy(person.invitedBy!),
                    if (person.invited > 0) words.personInvited(person.invited),
                  ].join(' · '),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: HoardColors.of(context).muted,
                  ),
                ),
                // Nobody acts on themselves here, or on someone else who
                // runs the server.
                if (!mine && !person.admin)
                  ExpansionTile(
                    initiallyExpanded: folds.isOpen(fold),
                    onExpansionChanged: (open) => folds.set(fold, open),
                    title: Text(
                      words.personManage(name),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: HoardColors.of(context).muted,
                      ),
                    ),
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 8),
                    shape: const Border(),
                    collapsedShape: const Border(),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    expandedAlignment: Alignment.topLeft,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () => act(
                              words.personSignOutAsk(name),
                              words.personSignOutYes(name),
                              () async => words.personSignedOut(
                                name,
                                await people.signOut(person),
                              ),
                            ),
                            child: Text(words.personSignOut(name)),
                          ),
                          if (person.suspended)
                            // Lifting takes nothing away: it is not asked
                            // about.
                            OutlinedButton(
                              onPressed: () => attempt(context, () async {
                                await people.suspend(person, suspended: false);
                                return true;
                              }, done: words.personLifted(name)),
                              child: Text(words.personLift(name)),
                            )
                          else
                            OutlinedButton(
                              onPressed: () => act(
                                words.personSuspendAsk(name),
                                words.personSuspend(name),
                                () async {
                                  await people.suspend(person, suspended: true);
                                  return words.personSuspendedSaid(name);
                                },
                              ),
                              child: Text(words.personSuspend(name)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            style: danger,
                            onPressed: () => act(
                              words.personDeleteAsk(name),
                              words.personDelete(name),
                              () async {
                                await people.delete(person);
                                return words.personDeleted(name);
                              },
                              loses: true,
                            ),
                            child: Text(words.personDelete(name)),
                          ),
                          if (person.invited > 0)
                            OutlinedButton(
                              style: danger,
                              onPressed: () => act(
                                words.personDeleteAllAsk(name, person.invited),
                                words.personDeleteAll(name, person.invited),
                                () async => words.personDeletedNames(
                                  (await people.delete(
                                    person,
                                    invited: true,
                                  )).join(', '),
                                ),
                                loses: true,
                              ),
                              child: Text(
                                words.personDeleteAll(name, person.invited),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
