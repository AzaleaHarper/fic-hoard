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
import 'package:fic_hoard/presentation/shared/section.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Brings a reading list kept somewhere else into the hoard.
class ImportPage extends StatefulWidget {
  const new({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _text = TextEditingController();
  final _ao3 = TextEditingController();

  // A file chosen is looked through as it is: it is not put in the box,
  // which is for what a reader can read and correct.
  PickedFile? _file;

  ({FoundWorks found, ImportCheck check})? _checked;
  ({int added, Shelf? shelf})? _done;
  Shelf _shelf = Shelf.toRead;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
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

  void _edited(String _) {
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
    setState(() {
      _text.clear();
      _file = file;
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
    final open = context.read<OpenLink>();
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
        Semantics(
          header: true,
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
              controller: _text,
              onChanged: _edited,
              minLines: 4,
              maxLines: 8,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                labelText: words.importLinks,
                hintText: words.importLinksHint,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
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
                if (file != null) Quiet(words.importFromFile(file.name)),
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
                  child: OutlinedButton.icon(
                    onPressed: () => open(list(rest)),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(label),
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
        Text(words.importOther(check.unsupportedCount)),
      if (found.over > 0) Text(words.importOver(importMost)),
    ];
    if (fresh + have == 0) {
      return [
        Text(
          check.unsupportedCount > 0
              ? words.importNoFics(check.unsupportedCount)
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
