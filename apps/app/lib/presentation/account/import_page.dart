import 'dart:async';

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/files.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/importing.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/about_app.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:fic_hoard/presentation/shared/front_page.dart';
import 'package:fic_hoard/presentation/shared/heading.dart';
import 'package:fic_hoard/presentation/shared/link_to.dart';
import 'package:fic_hoard/presentation/shared/not_filled_in.dart';
import 'package:fic_hoard/presentation/shared/section.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Brings a reading list kept somewhere else into the hoard.
/// An import under way: what was pasted or chosen, what the check found,
/// what was brought in. Kept above the screen (by the shell, from signing
/// in to signing out), so that a look at the hoard or at Account on the
/// way does not lose a list.
class ImportDraft {
  /// The most text a file's worth is put in the box for (about a hundred
  /// pages): more than that is looked through without being shown.
  static const fits = 200000;

  String text = '';
  PickedFile? file;
  ({FoundWorks found, ImportCheck check})? checked;
  ({int added, Shelf? shelf})? done;
  Shelf shelf = Shelf.toRead;
}

class ImportPage extends StatefulWidget {
  const new({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _text = TextEditingController();
  final _ao3 = TextEditingController();

  // What is being imported outlives a look at another screen: it is kept
  // above this one, for as long as the reader is signed in.
  late final ImportDraft _draft = context.read<ImportDraft>();

  PickedFile? get _file => _draft.file;
  set _file(PickedFile? to) => _draft.file = to;

  ({FoundWorks found, ImportCheck check})? get _checked => _draft.checked;
  set _checked(({FoundWorks found, ImportCheck check})? to) =>
      _draft.checked = to;

  ({int added, Shelf? shelf})? get _done => _draft.done;
  set _done(({int added, Shelf? shelf})? to) => _draft.done = to;

  Shelf get _shelf => _draft.shelf;
  set _shelf(Shelf to) => _draft.shelf = to;

  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _text.text = _draft.text;
    unawaited(_recall());
  }

  @override
  void dispose() {
    _text.dispose();
    _ao3.dispose();
    super.dispose();
  }

  Future<void> _recall() async {
    final name = await context.read<Session>().store.read(StoreKey.ao3Name);
    if (mounted && name != null) setState(() => _ao3.text = name);
  }

  void _edited(String typed) {
    _draft.text = typed;
    if (_file == null && _checked == null && _done == null) return;
    setState(() {
      _file = null;
      _checked = null;
      _done = null;
    });
  }

  Future<void> _check() async {
    final words = AppLocalizations.of(context);
    final text = _file?.text ?? _text.text;
    if (text.trim().isEmpty) {
      say(ScaffoldMessenger.of(context), words.importNothingTyped, bad: true);
      return;
    }
    final hoard = context.read<Hoard>();
    setState(() {
      _busy = true;
      _done = null;
    });
    await attempt(context, () async {
      final found = worksIn(text);
      final check = found.works.isEmpty
          ? const ImportCheck()
          : await hoard.checkList(found);
      if (mounted) setState(() => _checked = (found: found, check: check));
      return true;
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _choose() async {
    final words = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final PickedFile? file;
    try {
      file = await context.read<PickFile>()();
    } on FileTooLarge {
      say(messenger, words.importFileTooLarge, bad: true);
      return;
    } on Exception {
      say(messenger, words.importFileUnread, bad: true);
      return;
    }
    if (file == null || !mounted) return;
    final chosen = file;
    setState(() {
      // What was read from it goes in the box, where the reader can see
      // and correct it: unless it is more than a box can hold, when it is
      // looked through as it is.
      _text.text = chosen.text.length <= ImportDraft.fits ? chosen.text : '';
      _draft.text = _text.text;
      _file = chosen;
      _checked = null;
    });
    await _check();
  }

  Future<void> _bring() async {
    final checked = _checked;
    if (checked == null) return;
    final hoard = context.read<Hoard>();
    setState(() => _busy = true);
    await attempt(context, () async {
      final added = await hoard.bringIn(checked.found, _shelf);
      if (added == null) return false;
      if (mounted) {
        setState(() {
          _done = (added: added, shelf: checked.found.export ? null : _shelf);
          _checked = null;
          _file = null;
          _text.clear();
          _draft.text = '';
        });
      }
      return true;
    });
    if (mounted) setState(() => _busy = false);
  }

  void _named(String typed) {
    final name = typed.trim();
    setState(() {});
    unawaited(
      context.read<Session>().store.write(
        StoreKey.ao3Name,
        name.isEmpty ? null : name,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final file = _file;
    final checked = _checked;
    final done = _done;
    final name = _ao3.text.trim();
    Uri list(String rest) => Uri.parse(
      'https://archiveofourown.org/users/${Uri.encodeComponent(name)}/$rest',
    );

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
          child: Text(words.importTitle, style: theme.textTheme.headlineSmall),
        ),
        const SizedBox(height: 8),
        Text(words.importIntro),
        const SizedBox(height: 12),
        Section(
          title: words.importListTitle,
          children: [
            Quiet(words.importListHelp),
            const SizedBox(height: 12),
            TextField(
              autofillHints: notFilledIn,
              controller: _text,
              onChanged: _edited,
              minLines: 4,
              maxLines: 8,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                labelText: file == null || _text.text.isEmpty
                    ? words.importLinks
                    : words.importLinksFrom(file.name),
                hintText: words.importLinksHint,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            if (context.read<AboutApp>().shell != null)
              Quiet(words.importFileNoPick)
            else
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _choose,
                    icon: const Icon(Icons.upload_file),
                    label: Text(words.importChooseFile),
                  ),
                  if (file != null && _text.text.isEmpty)
                    Quiet(words.importFromFile(file.name)),
                ],
              ),
            if (checked == null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton(
                  onPressed: _busy ? null : _check,
                  child: Text(words.importCheck),
                ),
              ),
            ],
            if (checked != null)
              Notice(
                children: _found(
                  words,
                  checked.found,
                  checked.check,
                  theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (done != null)
              Notice(
                children: [
                  Text(
                    done.shelf == null
                        ? words.importDone(done.added)
                        : words.importDoneOnto(
                            done.added,
                            shelfName(words, done.shelf!),
                          ),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(words.importDoneHelp),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => context.go('/hoard'),
                    child: Text(words.importGoToHoard),
                  ),
                ],
              ),
          ],
        ),
        Section(
          title: words.importAo3Title,
          children: [
            Quiet(
              context.read<AboutApp>().reads
                  ? words.importAo3HelpHere
                  : words.importAo3Help,
            ),
            const SizedBox(height: 12),
            TextField(
              autofillHints: notFilledIn,
              controller: _ao3,
              onChanged: _named,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: words.importAo3Name,
                helperText: words.importAo3NameHelp,
                helperMaxLines: 3,
                counterText: '',
              ),
            ),
            const SizedBox(height: 8),
            if (name.isEmpty)
              Quiet(words.importAo3NoName)
            else
              for (final (label, help, rest) in [
                (
                  words.importAo3Later,
                  words.importAo3LaterHelp,
                  'readings?show=to-read',
                ),
                (
                  words.importAo3History,
                  words.importAo3HistoryHelp,
                  'readings',
                ),
                (
                  words.importAo3Bookmarks,
                  words.importAo3BookmarksHelp,
                  'bookmarks',
                ),
              ]) ...[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutsideLink(
                    list(rest),
                    builder: (context, open) => OutlinedButton.icon(
                      onPressed: open,
                      icon: const Icon(Icons.open_in_new),
                      label: Text(label),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 10),
                  child: Quiet(help),
                ),
              ],
          ],
        ),
      ],
    );
  }

  /// What was found in the list, and what can be done with it.
  List<Widget> _found(
    AppLocalizations words,
    FoundWorks found,
    ImportCheck check,
    TextStyle? strong,
  ) {
    final fresh = check.fresh.length;
    final have = check.have.length;
    final others = [
      if (check.unsupportedCount > 0)
        Text(words.importOther(check.unsupportedCount, sitesSaid(words))),
      if (found.over > 0) Text(words.importOver(importMost)),
    ];
    if (fresh + have == 0) {
      return [
        Text(
          check.unsupportedCount > 0
              ? words.importNoFics(check.unsupportedCount, sitesSaid(words))
              : words.importNoLinks,
        ),
      ];
    }
    if (fresh == 0) return [Text(words.importAllHave(have)), ...others];
    return [
      Text(words.importToImport(fresh), style: strong),
      if (have > 0) Text(words.importHave(have)),
      ...others,
      if (found.export) ...[
        const SizedBox(height: 6),
        Quiet(words.importIsExport),
      ] else ...[
        const SizedBox(height: 10),
        Choice<Shelf>(
          label: words.importPutOn,
          value: _shelf,
          options: [
            for (final shelf in shelvesInOrder)
              (shelf, shelfName(words, shelf, long: true)),
          ],
          onChanged: (shelf) => setState(() => _shelf = shelf),
        ),
      ],
      const SizedBox(height: 10),
      FilledButton(
        onPressed: _busy ? null : _bring,
        child: Text(words.importBring(fresh)),
      ),
    ];
  }
}
