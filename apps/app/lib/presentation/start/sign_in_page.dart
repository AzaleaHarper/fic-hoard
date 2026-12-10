import 'dart:async';

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/offline/outbox.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/enter_pressed.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:fic_hoard/presentation/shared/section.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Sign in, or create an account: one screen, two forms.
class SignInPage extends StatefulWidget {
  const new({this.invite, super.key});

  /// The code from an invite link (`/sign-in?invite=CODE`). With one, the
  /// screen opens on "Create account" with the code filled in.
  final String? invite;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  // What has been typed survives a refused attempt and switching between
  // the two forms.
  final _username = TextEditingController();
  final _password = TextEditingController();
  late final _invite = TextEditingController(text: widget.invite ?? '');
  late bool _creating = _invited;
  String? _problem;

  // Whether the phone still holds what the reader read with no connection
  // before the server signed them out: said with how they came here.
  bool _untoldKept = false;

  // The boxes left empty at the last press, each said at its own box
  // until something is typed in it.
  final _missing = <TextEditingController>{};
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _inviteFocus = FocusNode();

  bool get _invited => (widget.invite ?? '').isNotEmpty;

  @override
  void initState() {
    super.initState();
    unawaited(_lookForUntold());
  }

  Future<void> _lookForUntold() async {
    final kept = await context.read<Outbox?>()?.untold() ?? false;
    if (mounted && kept) setState(() => _untoldKept = true);
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _invite.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _inviteFocus.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool withInvite}) async {
    final words = AppLocalizations.of(context);
    final session = context.read<Session>();
    if (session.busy) return;
    final username = _username.text.trim();
    final invite = _invite.text.trim();
    final missing = [
      if (username.isEmpty) (_username, _usernameFocus),
      if (_password.text.isEmpty) (_password, _passwordFocus),
      if (withInvite && invite.isEmpty) (_invite, _inviteFocus),
    ];
    if (missing.isNotEmpty) {
      setState(() {
        _problem = words.authFillIn;
        _missing
          ..clear()
          ..addAll([for (final (box, _) in missing) box]);
      });
      // The first empty box is where the reader goes on.
      missing.first.$2.requestFocus();
      return;
    }
    setState(() {
      _problem = null;
      _missing.clear();
    });
    try {
      if (_creating) {
        await session.createAccount(
          username: username,
          password: _password.text,
          invite: withInvite ? invite : null,
        );
      } else {
        await session.signIn(username: username, password: _password.text);
      }
    } on ApiError catch (e) {
      // The server's own sentence: it knows what was wrong.
      if (mounted) setState(() => _problem = e.message);
    } on Unreachable catch (e) {
      if (mounted) setState(() => _problem = failureText(words, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final session = context.watch<Session>();
    final signup = session.health?.signup ?? Signup.closed;
    final creating = _creating && signup != Signup.closed;
    final withInvite = creating && signup == Signup.invite;
    final problem = _problem;
    final inBrowser = !session.choosesServer;
    // How the reader came here, until they try to sign in.
    final notice = switch (session.notice) {
      _ when problem != null => null,
      null => null,
      SessionNotice.signedOut => words.noticeSignedOut,
      SessionNotice.signedOutUntold when inBrowser =>
        words.noticeSignedOutUntoldBrowser,
      SessionNotice.signedOutUntold => words.noticeSignedOutUntoldApp,
      SessionNotice.wasSignedOut => words.signedOutElsewhere,
    };
    void submit() => _submit(withInvite: withInvite);
    // Typed in, a box is no longer said to be empty.
    void typedIn(TextEditingController box) {
      if (_missing.contains(box)) setState(() => _missing.remove(box));
    }

    return FrontPage(
      page: creating ? words.authCreate : words.authSignIn,
      children: [
        if (notice != null)
          Notice(
            children: [
              Text(notice),
              // (Theirs still: signed out by the server, they chose to
              // lose nothing.)
              if (_untoldKept &&
                  session.notice == SessionNotice.wasSignedOut) ...[
                const SizedBox(height: 6),
                Text(words.noticeUntoldKept),
              ],
            ],
          ),
        const SizedBox(height: 24),
        if (creating && _invited) ...[
          Text(words.authInvited),
          const SizedBox(height: 16),
        ],
        AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('auth-username'),
                controller: _username,
                focusNode: _usernameFocus,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                onChanged: (_) => typedIn(_username),
                decoration: InputDecoration(
                  labelText: words.authUsername,
                  errorText: _missing.contains(_username)
                      ? words.authMissingUsername
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              EnterPressed(
                // (With a code to give, the form goes on after this box.)
                onEnter: () {
                  if (withInvite) return false;
                  submit();
                  return true;
                },
                child: TextField(
                  key: const Key('auth-password'),
                  controller: _password,
                  focusNode: _passwordFocus,
                  obscureText: true,
                  onChanged: (_) => typedIn(_password),
                  textInputAction: withInvite
                      ? TextInputAction.next
                      : TextInputAction.go,
                  onSubmitted: withInvite ? null : (_) => submit(),
                  autofillHints: [
                    if (creating)
                      AutofillHints.newPassword
                    else
                      AutofillHints.password,
                  ],
                  decoration: InputDecoration(
                    labelText: creating
                        ? words.authNewPassword
                        : words.authPassword,
                    errorText: !_missing.contains(_password)
                        ? null
                        : creating
                        ? words.authMissingNewPassword
                        : words.authMissingPassword,
                  ),
                ),
              ),
              if (withInvite) ...[
                const SizedBox(height: 12),
                EnterPressed(
                  onEnter: () {
                    submit();
                    return true;
                  },
                  child: TextField(
                    autofillHints: notFilledIn,
                    key: const Key('auth-invite'),
                    controller: _invite,
                    focusNode: _inviteFocus,
                    autocorrect: false,
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => submit(),
                    onChanged: (_) => typedIn(_invite),
                    decoration: InputDecoration(
                      labelText: words.authInvite,
                      errorText: _missing.contains(_invite)
                          ? words.authMissingInvite
                          : null,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // Beside the button that was pressed, under the boxes it is about.
        if (problem != null) ...[const SizedBox(height: 12), Problem(problem)],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: session.busy ? null : submit,
          child: Text(creating ? words.authCreate : words.authSignIn),
        ),
        if (withInvite && !_invited) ...[
          const SizedBox(height: 12),
          Quiet(words.authInviteOnly, center: true),
        ],
        if (signup == Signup.closed) ...[
          const SizedBox(height: 12),
          Quiet(words.authClosed, center: true),
        ],
        if (signup != Signup.closed)
          TextButton(
            onPressed: () => setState(() {
              _creating = !creating;
              _problem = null;
              _missing.clear();
            }),
            child: Text(creating ? words.authToSignIn : words.authToCreate),
          ),
        // Over this screen, not in place of it: what was typed is here to
        // come back to.
        PlaceLink(
          Front.privacy,
          child: TextButton(
            onPressed: () => unawaited(context.push(Front.privacy)),
            child: Text(words.privacyRead),
          ),
        ),
        if (session.choosesServer) ...[
          const SizedBox(height: 12),
          Quiet(words.authServer('${session.api?.server ?? ''}'), center: true),
          TextButton(
            onPressed: session.busy ? null : session.forgetServer,
            child: Text(words.authOtherServer),
          ),
        ],
      ],
    );
  }
}
