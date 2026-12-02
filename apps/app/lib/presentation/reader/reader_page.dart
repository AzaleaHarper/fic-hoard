import 'dart:async';

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/reader/reader.dart';
import 'package:fic_hoard/application/reader/reader_settings.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:fic_hoard/presentation/reader/reader_device.dart';
import 'package:fic_hoard/presentation/reader/text_panel.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// A fic read on its own site, inside the app: the site's page, or the
/// chapter out of it drawn by the app, with a line underneath that says
/// what the hoard has of it.
class ReaderPage extends StatefulWidget {
  const new({required this.address, super.key});

  /// The page of a fic site to open.
  final Uri address;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage>
    with WidgetsBindingObserver
    implements SiteDialogs {
  /// How often the page is looked at.
  static const _every = Duration(seconds: 1);

  late final ReaderDevice _device = context.read<ReaderDevice>();
  late final SiteWindow _site = _device.openSite();
  final _place = ChapterPlace();
  ReaderSettings? _settings;
  Reader? _reader;
  Timer? _looking;

  /// True while how the text looks is shown to change.
  var _adjusting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  Future<void> _start() async {
    final session = context.read<Session>();
    final now = context.read<Now>();
    final settings = await ReaderSettings.load(session.store);
    if (!mounted) return;
    final reader = Reader(
      site: _site.view,
      screen: _place,
      settings: settings,
      fics: () => session.api,
      catalogue: () => session.api,
      openOutside: _device.openOutside,
      now: now,
      onSignedOut: session.signedOutElsewhere,
    );
    _site.view.dialogs = this;
    settings.addListener(_changed);
    reader.addListener(_changed);
    setState(() {
      _settings = settings;
      _reader = reader;
    });
    await reader.open(widget.address);
    _look();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Looks at the page from now on, while the reader is here.
  void _look() {
    _looking?.cancel();
    _looking = Timer.periodic(_every, (_) => unawaited(_reader?.look()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_reader != null) _look();
    } else {
      // Gone from the screen: nothing is being read, and where the reader
      // was is told now, while it still can be.
      _looking?.cancel();
      _looking = null;
      _reader?.leaving();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _looking?.cancel();
    _reader?.leaving();
    _settings?.removeListener(_changed);
    if (identical(_site.view.dialogs, this)) _site.view.dialogs = null;
    _reader?.dispose();
    _place.dispose();
    super.dispose();
  }

  void _leave() {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/');
    }
  }

  /// The phone's back: the text settings away first, then a page back in
  /// the site, and out of the reader when there is none.
  Future<void> _back() async {
    if (_adjusting) {
      setState(() => _adjusting = false);
      return;
    }
    final went = await _reader?.back() ?? false;
    if (!went && mounted) _leave();
  }

  Future<void> _openInBrowser() async {
    final words = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final at = await _site.view.address() ?? widget.address;
    try {
      await _device.openInBrowser(at);
    } on Exception {
      _warn(messenger, words.readerNoBrowser);
    }
  }

  Future<void> _hoardAll(int count) async {
    final words = AppLocalizations.of(context);
    final shelf = await showDialog<Shelf>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(words.readerWhichShelf(count)),
        children: [
          for (final shelf in const [
            Shelf.toRead,
            Shelf.reading,
            Shelf.waiting,
            Shelf.finished,
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(shelf),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    words.readerPutOn(shelfName(words, shelf, long: true)),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16, top: 8),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(words.cancel),
              ),
            ),
          ),
        ],
      ),
    );
    if (shelf != null) await _reader?.hoardAll(shelf);
  }

  @override
  Future<void> say(String message) async {
    if (!mounted) return;
    final words = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(words.readerPageOk),
          ),
        ],
      ),
    );
  }

  @override
  Future<bool> ask(String message) async {
    if (!mounted) return false;
    return await confirm(
      context,
      question: message,
      yes: AppLocalizations.of(context).readerPageYes,
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    final reader = _reader;
    final settings = _settings;
    final look = settings?.look ?? const TextLook();
    final paper = PaperColours.of(
      look.paper,
      phoneIsDark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    );
    final chapter = reader?.chapter;
    final showsChapter = reader?.showsChapter ?? true;
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: Scaffold(
        backgroundColor: colors.brand,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TopRow(
                showsChapter: showsChapter,
                canSwitch: reader?.canSwitch ?? false,
                onClose: _leave,
                onAdjust: chapter == null
                    ? null
                    : () => setState(() => _adjusting = !_adjusting),
                onSwitch: () {
                  setState(() => _adjusting = false);
                  unawaited(reader?.switchView());
                },
                onBrowser: _openInBrowser,
              ),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Always there, and its size: the page goes on loading
                    // under the chapter drawn out of it.
                    ExcludeSemantics(
                      excluding: showsChapter,
                      child: Listener(
                        onPointerDown: (_) => reader?.touched(),
                        child: Semantics(
                          label: words.readerSitePage,
                          container: true,
                          child: _site.window,
                        ),
                      ),
                    ),
                    if (showsChapter)
                      Positioned.fill(
                        child: Listener(
                          behavior: HitTestBehavior.opaque,
                          child: reader == null || chapter == null
                              ? ColoredBox(
                                  color: Color(paper.paper),
                                  child: Center(
                                    child: Text(
                                      words.readerLoading,
                                      style: TextStyle(
                                        color: Color(paper.quiet),
                                      ),
                                    ),
                                  ),
                                )
                              : ChapterView(
                                  chapter: chapter,
                                  look: look,
                                  place: _place,
                                  onLink: (link) =>
                                      unawaited(reader.follow(link)),
                                  onNext: chapter.next == null
                                      ? null
                                      : () => unawaited(reader.next()),
                                  onPrevious: chapter.previous == null
                                      ? null
                                      : () => unawaited(reader.previous()),
                                  onLaidOut: reader.laidOut,
                                ),
                        ),
                      ),
                  ],
                ),
              ),
              if (_adjusting && showsChapter && settings != null)
                TextPanel(
                  look: look,
                  onChanged: (to) => settings.look = to,
                  onClose: () => setState(() => _adjusting = false),
                )
              else if (reader?.line case final line?)
                _Line(
                  line: line,
                  busy: reader!.busy,
                  unhoarded: reader.unhoarded,
                  onLeave: _leave,
                  onHoardIt: () => unawaited(reader.hoardIt()),
                  onUndo: () => unawaited(reader.undo()),
                  onStartAgain: () => unawaited(reader.startAgain()),
                  onTryAgain: reader.tryAgain,
                  onNextPage: () => unawaited(reader.nextPage()),
                  onHoardAll: () => unawaited(_hoardAll(reader.unhoarded)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Says [text] over the page, as something that went wrong. (Here, where
/// `say` is the app's and not what a site's page wants said.)
void _warn(ScaffoldMessengerState messenger, String text) =>
    say(messenger, text, bad: true);

/// The reader's own controls, above the page.
class _TopRow extends StatelessWidget {
  const new({
    required this.showsChapter,
    required this.canSwitch,
    required this.onClose,
    required this.onAdjust,
    required this.onSwitch,
    required this.onBrowser,
  });

  final bool showsChapter;
  final bool canSwitch;
  final VoidCallback onClose;
  final VoidCallback? onAdjust;
  final VoidCallback onSwitch;
  final VoidCallback onBrowser;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    final plain = TextButton.styleFrom(
      foregroundColor: colors.onBrand,
      disabledForegroundColor: colors.onBrand.withValues(alpha: 0.5),
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 15),
    );
    // Each as wide as its words, and on two lines before it pushes
    // another off the screen (a narrow phone, large text).
    Widget button(String label, VoidCallback? onPressed) => Flexible(
      child: TextButton(
        style: plain,
        onPressed: onPressed,
        child: Text(
          label,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: words.readerClose,
            color: colors.onBrand,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: onClose,
            icon: const Icon(Icons.close),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (showsChapter) button(words.readerAdjust, onAdjust),
                if (canSwitch)
                  button(
                    showsChapter ? words.readerViewSite : words.readerUseReader,
                    onSwitch,
                  ),
                if (!showsChapter) button(words.readerOpenBrowser, onBrowser),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The one thing to do, on the reader's dark bar: the green the reader's
/// settings mark what is chosen with, in either scheme.
const _action = Color(0xFF237A52);

/// What the hoard has of the page, said under it, with the one thing
/// there is to do about it.
class _Line extends StatelessWidget {
  const new({
    required this.line,
    required this.busy,
    required this.unhoarded,
    required this.onLeave,
    required this.onHoardIt,
    required this.onUndo,
    required this.onStartAgain,
    required this.onTryAgain,
    required this.onNextPage,
    required this.onHoardAll,
  });

  final ReaderLine line;
  final bool busy;
  final int unhoarded;
  final VoidCallback onLeave;
  final VoidCallback onHoardIt;
  final VoidCallback onUndo;
  final VoidCallback onStartAgain;
  final VoidCallback onTryAgain;
  final VoidCallback onNextPage;
  final VoidCallback onHoardAll;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    String of(int? posted) => posted?.toString() ?? words.readerUnknownCount;
    final (String text, String? label, VoidCallback? press) = switch (line) {
      SignInLine() => (words.readerSignIn, words.readerBackToApp, onLeave),
      LookingLine() => (words.readerLooking, null, null),
      NotHoardedLine() => (
        words.readerNotHoarded,
        words.readerHoardIt,
        onHoardIt,
      ),
      HoardedLine(:final entry) => (
        words.readerHoarded(
          shelfName(words, entry.status),
          entry.lastChapter,
          of(entry.work.chaptersPosted),
        ),
        null,
        null,
      ),
      BackWhereLine(:final percent, :final chapter) => (
        words.readerBackWhere(percent, chapter),
        words.readerStartAgain,
        onStartAgain,
      ),
      MarkedLine(:final chapter, of: final posted) => (
        words.readerMarked(chapter, of(posted)),
        words.readerUndo,
        onUndo,
      ),
      UndoneLine(:final chapter, of: final posted) => (
        words.readerUndone(chapter, of(posted)),
        null,
        null,
      ),
      SiteAsksLine() => (words.readerSiteAsks, null, null),
      ListingLine(:final hoarded, :final fics, :final next) => (
        words.readerListing(hoarded, fics),
        unhoarded == 0
            ? (next ? words.readerNextPage : null)
            : hoarded == 0
            ? words.readerHoardAll(unhoarded)
            : words.readerHoardOthers(unhoarded),
        unhoarded == 0 ? onNextPage : onHoardAll,
      ),
      FailedLine(:final failure) => (
        words.didNotWork(failureText(words, failure)),
        words.readerTryAgain,
        onTryAgain,
      ),
    };
    return Material(
      color: colors.brand,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: 16,
            end: 8,
            top: 4,
            bottom: 4,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    text,
                    style: TextStyle(color: colors.onBrand, fontSize: 15),
                  ),
                ),
              ),
              if (label != null) ...[
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _action,
                    disabledBackgroundColor: _action.withValues(alpha: 0.5),
                    disabledForegroundColor: colors.onBrand.withValues(
                      alpha: 0.7,
                    ),
                    foregroundColor: colors.onBrand,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: busy ? null : press,
                  child: Text(label),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
