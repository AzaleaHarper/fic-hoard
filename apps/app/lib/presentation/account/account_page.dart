import 'dart:async';

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/account/my_account.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/files.dart';
import 'package:fic_hoard/application/offline/shelf_keeper.dart';
import 'package:fic_hoard/application/updates/update_checks.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/account/delete_dialog.dart';
import 'package:fic_hoard/presentation/shared/about_app.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:fic_hoard/presentation/shared/section.dart';
import 'package:fic_hoard/presentation/shared/sign_out.dart';
import 'package:fic_hoard/presentation/shared/visits.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:fic_hoard/presentation/updates/checks_section.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Where the browser script is installed from: the newest release.
final Uri scriptAddress = Uri.parse(
  'https://github.com/AzaleaHarper/fic-hoard/releases/latest/download/'
  'fic-hoard.user.js',
);

/// The name the reader's data is saved under.
const exportName = 'fic-hoard-export.json';

/// The reader's own account: where they are signed in, what else can act
/// as them, who they have invited, and the ways out.
class AccountPage extends StatefulWidget {
  const new({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> with Visits {
  late final MyAccount _mine = context.read<MyAccount>();
  final _tokenName = TextEditingController();
  final _inviteNote = TextEditingController();
  final _current = TextEditingController();
  final _next = TextEditingController();

  // What is wrong with what was typed, said beside the box it is in until
  // that box is typed into again (not along the bottom, for a few
  // seconds).
  String? _tokenProblem;
  String? _currentProblem;
  String? _nextProblem;
  // Ticked to start with each time the page is opened.
  bool _withdrawTokens = true;

  @override
  String get path => '/account';

  // Asked at every visit: a token is used, an invite is taken up, another
  // device signs in, all while the reader is elsewhere.
  @override
  void visited() => unawaited(_mine.load());

  // A code shown once was said not to be shown again: it is not there
  // when the reader comes back from another screen.
  @override
  void left() => _mine.putAway();

  @override
  void dispose() {
    _tokenName.dispose();
    _inviteNote.dispose();
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _copy(String text, String said) async {
    final words = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: text));
      say(messenger, said);
    } on PlatformException {
      say(messenger, words.copyFailed, bad: true);
    }
  }

  Future<void> _createToken() async {
    final words = AppLocalizations.of(context);
    final name = _tokenName.text.trim();
    if (name.isEmpty) {
      setState(() => _tokenProblem = words.tokenNameEmpty);
      return;
    }
    await attempt(context, () async {
      final made = await _mine.createToken(name);
      if (made) _tokenName.clear();
      return made;
    });
  }

  Future<void> _changePassword() async {
    final words = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (_current.text.isEmpty || _next.text.isEmpty) {
      setState(() {
        _currentProblem = _current.text.isEmpty
            ? words.passwordBothNeeded
            : null;
        _nextProblem = _next.text.isEmpty ? words.passwordBothNeeded : null;
      });
      return;
    }
    if (_next.text.trim().length < 10) {
      setState(() => _nextProblem = words.passwordTooShort);
      return;
    }
    final hasTokens = _mine.access?.tokens.isNotEmpty ?? false;
    await attempt(context, () async {
      final done = await _mine.changePassword(
        current: _current.text,
        password: _next.text,
        withdrawTokens: hasTokens && _withdrawTokens,
      );
      if (done == null) return false;
      // The form is done with: whatever filled it in (the phone's password
      // manager, a browser) is told so while the new password is still in
      // it, and offers to keep that one.
      TextInput.finishAutofillContext();
      _current.clear();
      _next.clear();
      say(
        messenger,
        [
          words.passwordChanged(done.ended),
          if (done.withdrawn > 0) words.passwordTokensWithdrawn(done.withdrawn),
        ].join(' '),
      );
      return true;
    });
  }

  Future<void> _download(SaveFile save) async {
    final words = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await attempt(context, () async {
      try {
        final saved = await save(name: exportName, text: await _mine.export());
        if (saved) say(messenger, words.dataSaved);
        return saved;
      } on FileNotSaved {
        say(messenger, words.dataNotSaved, bad: true);
        return false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final session = context.watch<Session>();
    final mine = context.watch<MyAccount>();
    final account = session.account;
    final access = mine.access;
    final invites = mine.invites ?? const <Invite>[];
    final about = context.read<AboutApp>();
    final server = '${session.api?.server.origin}';
    Future<void> createInvite() => attempt(context, () async {
      final made = await mine.createInvite(_inviteNote.text);
      if (made) _inviteNote.clear();
      return made;
    });
    final heading = ScreenHeading(
      2,
      child: Text(words.tabAccount, style: theme.textTheme.headlineSmall),
    );

    // Nothing is known yet: the screen says so, or why, and keeps the way
    // out in reach.
    if (account == null || access == null) {
      final problem = mine.problem;
      return PlaceBody(
        children: [
          heading,
          const SizedBox(height: 12),
          if (problem == null)
            Quiet(words.looking)
          else ...[
            Problem(words.accountNotLoaded(failureText(words, problem))),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: mine.loading ? null : mine.load,
                  child: Text(words.unreachableRetry),
                ),
                OutlinedButton(
                  onPressed: session.busy
                      ? null
                      : () => signOutAsked(context, withoutServer: false),
                  child: Text(words.accountSignOut),
                ),
              ],
            ),
          ],
        ],
      );
    }

    final admin = account.admin;
    final left = account.invitesLeft;
    final mayInvite = admin || (left ?? 0) > 0;
    final newCode = mine.newCode;
    final newToken = mine.newToken;
    final newInvite = mine.newInvite;
    final save = context.read<SaveFile?>();
    final signup = session.health?.signup;

    return PlaceBody(
      children: [
        heading,
        const SizedBox(height: 12),
        Section(
          title: words.accountSignedIn(account.username),
          children: [
            Quiet(
              mine.elsewhere > 0
                  ? words.accountElsewhere(mine.elsewhere)
                  : words.accountHereOnly,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: session.busy
                      ? null
                      : () => signOutAsked(context, withoutServer: false),
                  child: Text(words.accountSignOut),
                ),
                // Offered when there is somewhere else: with nowhere to
                // sign out of, it could only answer "nothing to do".
                if (mine.elsewhere > 0)
                  OutlinedButton(
                    onPressed: () => attempt(context, () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final ended = await mine.signOutElsewhere();
                      if (ended == null) return false;
                      say(messenger, words.accountSignedOutElsewhere(ended));
                      return true;
                    }),
                    child: Text(words.accountSignOutElsewhere),
                  ),
              ],
            ),
          ],
        ),
        Section(
          title: words.readingTitle,
          children: [
            Quiet(words.readingHelp),
            const SizedBox(height: 10),
            PlaceLink(
              readingPath,
              child: OutlinedButton(
                onPressed: () => context.go(readingPath),
                child: Text(words.readingOpen),
              ),
            ),
          ],
        ),
        if (admin)
          Section(
            title: words.runningTitle,
            children: [
              Quiet(words.runningHelp),
              const SizedBox(height: 10),
              PlaceLink(
                peoplePath,
                child: OutlinedButton(
                  onPressed: () => context.go(peoplePath),
                  child: Text(words.runningManage),
                ),
              ),
            ],
          ),
        Section(
          title: words.scriptTitle,
          children: [
            Quiet(words.scriptHelp(sitesSaid(words, all: true))),
            const SizedBox(height: 10),
            Text(words.scriptStep1),
            const SizedBox(height: 8),
            Text(words.scriptStep2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutsideLink(
                scriptAddress,
                builder: (context, open) => TextButton.icon(
                  onPressed: open,
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: Text(words.scriptInstall),
                ),
              ),
            ),
            Text(words.scriptStep3),
            if (newCode != null)
              Notice(
                children: [
                  Text(words.codeShown),
                  Secret(newCode, name: words.codeBox),
                  FilledButton(
                    onPressed: () => _copy(newCode, words.codeCopied),
                    child: Text(words.codeCopy),
                  ),
                ],
              ),
            const SizedBox(height: 10),
            if (newCode == null)
              FilledButton(
                onPressed: () => attempt(context, mine.createCode),
                child: Text(words.codeCreate),
              )
            else
              OutlinedButton(
                onPressed: () => attempt(context, mine.createCode),
                child: Text(words.codeCreateAnother),
              ),
          ],
        ),
        Section(
          title: words.tokensTitle,
          children: [
            Quiet(words.tokensHelp),
            if (newToken != null)
              Notice(
                children: [
                  Text(words.tokenShown(newToken.name)),
                  Secret(newToken.token, name: words.tokenBox(newToken.name)),
                  FilledButton(
                    onPressed: () => _copy(newToken.token, words.tokenCopied),
                    child: Text(words.tokenCopy),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            TextField(
              autofillHints: notFilledIn,
              controller: _tokenName,
              maxLength: 100,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _createToken(),
              onChanged: (_) {
                if (_tokenProblem != null) setState(() => _tokenProblem = null);
              },
              decoration: InputDecoration(
                labelText: words.tokenName,
                hintText: words.tokenNameHint,
                counterText: '',
                errorText: _tokenProblem,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _createToken,
              child: Text(words.tokenCreate),
            ),
            for (final token in access.tokens)
              Listed(
                title: token.name,
                about: token.lastUsedAt == null
                    ? words.tokenNeverUsed
                    : words.tokenLastUsed(longDate(context, token.lastUsedAt!)),
                action: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(color: theme.colorScheme.error),
                  ),
                  onPressed: () async {
                    final sure = await confirm(
                      context,
                      question: words.tokenRemoveAsk(token.name),
                      yes: words.tokenRemove,
                      loses: true,
                    );
                    if (!sure || !context.mounted) return;
                    await attempt(
                      context,
                      () => mine.removeToken(token),
                      done: words.tokenRemoved,
                    );
                  },
                  child: Text(
                    words.tokenRemove,
                    semanticsLabel: words.tokenRemoveFor(token.name),
                  ),
                ),
              ),
          ],
        ),
        // Shown to who may invite, and to who has invited: someone with
        // no allowance and no invites has nothing to see here.
        if (mayInvite || invites.isNotEmpty || newInvite != null)
          Section(
            title: words.invitesTitle,
            children: [
              Quiet(
                [
                  switch (signup) {
                    Signup.open => words.invitesOpen,
                    Signup.closed => words.invitesClosed,
                    _ => words.invitesByInvite,
                  },
                  if (left != null) words.invitesLeft(left),
                  words.invitesAnswer,
                ].join(' '),
              ),
              if (newInvite != null)
                Notice(
                  children: [
                    Text(words.inviteShown),
                    Secret(
                      '${mine.inviteLink(newInvite)}',
                      name: words.inviteBox,
                    ),
                    // (A thing of its own to a screen reader, after the
                    // box as it is to the eye: left to itself it is read
                    // out with the notice, code and all, before the box.)
                    Semantics(
                      container: true,
                      child: Quiet(words.inviteCodeAlone(newInvite.code)),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () => _copy(
                        '${mine.inviteLink(newInvite)}',
                        words.inviteCopied,
                      ),
                      child: Text(words.inviteCopy),
                    ),
                  ],
                ),
              if (mayInvite) ...[
                const SizedBox(height: 12),
                TextField(
                  autofillHints: notFilledIn,
                  controller: _inviteNote,
                  maxLength: 100,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => createInvite(),
                  decoration: InputDecoration(
                    labelText: words.inviteNote,
                    hintText: words.inviteNoteHint,
                    helperText: words.inviteNoteHelp,
                    helperMaxLines: 3,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: createInvite,
                  child: Text(words.inviteCreate),
                ),
              ],
              for (final invite in invites)
                Listed(
                  title: invite.note ?? words.inviteNoNote,
                  about: [
                    if (!invite.used)
                      words.inviteUnused
                    else if (invite.usedBy != null)
                      words.inviteUsedBy(invite.usedBy!)
                    else
                      words.inviteUsed,
                    words.inviteMade(longDate(context, invite.createdAt)),
                    // Whoever runs the server sees everyone's: whose it is.
                    if (admin &&
                        invite.by != null &&
                        invite.by != account.username)
                      words.inviteBy(invite.by!),
                  ].join(' · '),
                  action: invite.used
                      ? null
                      : OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                            side: BorderSide(color: theme.colorScheme.error),
                          ),
                          onPressed: () async {
                            final sure = await confirm(
                              context,
                              question: words.inviteWithdrawAsk,
                              yes: words.inviteWithdraw,
                              loses: true,
                            );
                            if (!sure || !context.mounted) return;
                            await attempt(
                              context,
                              () => mine.withdrawInvite(invite),
                              done: words.inviteWithdrawn,
                            );
                          },
                          child: Text(
                            words.inviteWithdraw,
                            semanticsLabel: words.inviteWithdrawFor(
                              invite.note ?? words.inviteNoNote,
                            ),
                          ),
                        ),
                ),
            ],
          ),
        Section(
          title: words.passwordTitle,
          children: [
            AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 6),
                  TextField(
                    controller: _current,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.password],
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (_currentProblem != null) {
                        setState(() => _currentProblem = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: words.passwordCurrent,
                      errorText: _currentProblem,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _next,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _changePassword(),
                    onChanged: (_) {
                      if (_nextProblem != null) {
                        setState(() => _nextProblem = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: words.passwordNew,
                      helperText: words.passwordNewHelp,
                      errorText: _nextProblem,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Quiet(words.passwordNote),
            // Asked each time, ticked to start with: a token made by
            // someone who had the password would otherwise outlive it.
            if (access.tokens.isNotEmpty)
              CheckboxListTile(
                value: _withdrawTokens,
                onChanged: (on) => setState(() => _withdrawTokens = on ?? true),
                title: Text(words.passwordWithdrawTokens),
                subtitle: Text(words.passwordWithdrawTokensHelp),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _changePassword,
              child: Text(words.passwordChange),
            ),
          ],
        ),
        Section(
          title: words.dataTitle,
          children: [
            Quiet(save == null ? words.dataHelpNoSave : words.dataHelp),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                PlaceLink(
                  importPath,
                  child: OutlinedButton(
                    onPressed: () => context.go(importPath),
                    child: Text(words.accountImport),
                  ),
                ),
                if (save != null)
                  OutlinedButton(
                    onPressed: () => _download(save),
                    child: Text(words.dataDownload),
                  ),
                PlaceLink(
                  privacyPath,
                  child: OutlinedButton(
                    onPressed: () => context.go(privacyPath),
                    child: Text(words.privacyRead),
                  ),
                ),
                // What the app is made with, and the typefaces it carries.
                OutlinedButton(
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: words.appName,
                  ),
                  child: Text(words.licencesRead),
                ),
              ],
            ),
          ],
        ),
        // On a phone that can check them while the app is closed.
        if (context.watch<UpdateChecks?>() != null) const ChecksSection(),
        // On a phone that keeps fics for reading offline.
        if (context.watch<ShelfKeeper?>() case final keeper?)
          Section(
            title: words.offlineTitle,
            children: [
              Quiet(words.offlineHelp),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(words.offlineKeepReading),
                subtitle: Text(words.offlineKeepReadingHelp),
                value: keeper.on,
                onChanged: (on) => unawaited(keeper.choose(on: on)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(words.offlineMobile),
                subtitle: Text(words.offlineMobileHelp),
                value: keeper.overMobile,
                onChanged: keeper.on
                    ? (on) => unawaited(keeper.chooseMobile(on: on))
                    : null,
              ),
            ],
          ),
        // On a device that chose its server: which, and the way to another.
        if (session.choosesServer || about.shell != null)
          Section(
            title: words.thisAppTitle,
            children: [
              Quiet(switch ((about.version, about.shell?.server ?? server)) {
                (null, final server) => words.thisAppConnected(server),
                (final version?, final server) when about.android =>
                  words.thisAppVersionAndroid(version, server),
                (final version?, final server) => words.thisAppVersion(
                  version,
                  server,
                ),
              }),
              // Where fics open inside the app: what that is, and that
              // it is nobody's but the app's own doing.
              if (about.reads) ...[
                const SizedBox(height: 8),
                Quiet(words.thisAppReader),
              ],
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () async {
                  final sure = await confirm(
                    context,
                    question: words.thisAppChangeAsk,
                    yes: words.thisAppChangeYes,
                    loses: true,
                  );
                  if (!sure) return;
                  if (about.shell case final shell?) {
                    shell.changeServer();
                  } else {
                    await session.forgetServer();
                  }
                },
                child: Text(words.thisAppChange),
              ),
            ],
          ),
        Section(
          title: words.deleteTitle,
          children: [
            Quiet(admin ? words.deleteAdmin : words.deleteHelp),
            if (!admin) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  side: BorderSide(color: theme.colorScheme.error),
                ),
                onPressed: () => showDeleteDialog(context),
                child: Text(words.deleteMine),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
