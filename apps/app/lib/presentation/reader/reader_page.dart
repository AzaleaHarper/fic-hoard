import 'dart:async';

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/offline/offline_fics.dart';
import 'package:fic_hoard/application/offline/outbox.dart';
import 'package:fic_hoard/application/reader/reader.dart';
import 'package:fic_hoard/application/reader/reader_settings.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:fic_hoard/presentation/reader/old_web_view_page.dart';
import 'package:fic_hoard/presentation/reader/reader_device.dart';
import 'package:fic_hoard/presentation/reader/text_panel.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/key_scroll.dart';
import 'package:fic_hoard/presentation/shared/said_as_it_changes.dart';
import 'package:fic_hoard/presentation/shared/system_bars.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:fic_hoard/presentation/shared/wording.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// A fic read on its own site, inside the app: the chapter out of its
/// page drawn by the app with nothing else on the screen, or the site's
/// page itself. What the hoard has of it, and everything there is to do,
/// is in a menu that comes down over the chapter when the reader touches
/// it.
class ReaderPage extends StatefulWidget {
  const new({required this.address, this.onLeft, this.copy = false, super.key});

  /// The page of a fic site to open.
  final Uri address;

  /// True to read the fic's copy downloaded to the phone, not its site.
  final bool copy;

  /// Called once the reader has been left, where leaving it goes on
  /// somewhere: back to the app a link was opened from.
  final Future<void> Function()? onLeft;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

/// How much of the menu shows.
enum _Menu {
  /// None of it: the chapter, and nothing else.
  away,

  /// What the hoard has of the page, and the one thing to do about it.
  line,

  /// That, and everything else there is to do.
  open,
}

class _ReaderPageState extends State<ReaderPage>
    with WidgetsBindingObserver, RestorationMixin
    implements SiteDialogs {
  /// How often the page is looked at.
  static const _every = Duration(seconds: 1);

  late final ReaderDevice _device = context.read<ReaderDevice>();
  late final SiteWindow _site = _window();

  /// The fic's copy on the phone, where it is read from there.
  late final KeptCopy? _copy = widget.copy
      ? switch (ficAt(widget.address)) {
          final fic? => _device.offline?.downloads.copyOf(fic),
          null => null,
        }
      : null;

  /// The site's page; or, reading a downloaded copy, the copy in its
  /// place (it has no page to show: the chapter is all there is).
  SiteWindow _window() => switch ((_copy, _device.offline)) {
    (final copy?, final offline?) => (
      view: offline.openCopy(copy),
      window: const _NoSitePage(),
    ),
    _ => _device.openSite(),
  };
  final _place = ChapterPlace();

  /// The reader page as a whole, for the keyboard: what a touch on the
  /// page does, a key does (see [_key]). Only heard through, never on.
  final _page = FocusNode(
    debugLabel: 'reader',
    skipTraversal: true,
    canRequestFocus: false,
  );

  /// Around what comes down over the page: where the keyboard goes when
  /// the menu was asked for with a key.
  final _over = FocusNode(debugLabel: 'reader menu', skipTraversal: true);
  ReaderSettings? _settings;
  Reader? _reader;
  Timer? _looking;

  /// What shows a site's page on this phone, when it is too old to read
  /// one with: said, in place of a page that would never load.
  WebViewPart? _tooOld;

  /// True while the phone is asked again about it.
  var _asking = false;

  /// True once it is known that the phone can read a site's page: until
  /// then no window on the site is made. (Where there is nothing to ask,
  /// it is known from the start.)
  late var _canRead = _device.webView == null;

  /// True while how the text looks is shown to change.
  var _adjusting = false;

  /// True once the reader has been closed from here.
  var _left = false;

  /// The readers open, the one in front last; and whether this one has
  /// been found under another.
  static final _open = <_ReaderPageState>[];
  var _covered = false;

  /// What shows of the menu. A chapter opens with none of it.
  _Menu _menu = _Menu.away;

  /// True while the reader is told, the first time a chapter is read on
  /// this device, that touching the page brings the menu.
  var _hinting = false;

  /// How tall what came over the top of the chapter by itself is (the
  /// line that says the fic is not hoarded, the hint of how the menu
  /// comes): the chapter starts that much lower, and its title is not
  /// under it. Kept while the chapter is open, so that nothing moves when
  /// the line goes; a chapter that was not at its top is left as it is.
  var _headroom = 0.0;
  final GlobalKey<State<StatefulWidget>> _overBox = GlobalKey();

  /// The kind of line last said, and the kinds the reader has been shown
  /// without asking in this chapter.
  Type? _said;
  final _told = <Type>{};

  /// The chapter those were said in.
  String? _toldIn;

  /// Which chapter is in front: of the reader view's, or of the site's page.
  String? get _chapterHere => switch (_reader?.chapter) {
    final chapter? => '${chapter.site} ${chapter.title} ${chapter.here}',
    null => _at.value,
  };

  /// True where the chapter is all there is on the screen: the menu is
  /// then away until asked for. Not for someone finding their way with a
  /// screen reader or a switch, who has no page to touch for it: the line
  /// stays for them, as it does over a site's page.
  bool get _alone =>
      (_reader?.showsChapter ?? true) &&
      !MediaQuery.accessibleNavigationOf(context);

  /// Where the reader is, for the phone to keep while the app is out of
  /// its memory: the page of the site on the screen (not the one the
  /// reader was opened on) and how far through the chapter. Coming back to
  /// the app after the phone has put it away is then coming back to the
  /// page, not to the start.
  final _at = RestorableStringN(null);
  final _through = RestorableDouble(0);
  late final ReaderClosed _closed;
  late final BarsGround _bars;

  @override
  String get restorationId => 'reader';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_at, 'at');
    registerForRestoration(_through, 'through');
    if (initialRestore) unawaited(_start());
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open.add(this);
    _closed = context.read<ReaderClosed>();
    _bars = context.read<BarsGround>();
  }

  Future<void> _start() async {
    final session = context.read<Session>();
    final now = context.read<Now>();
    final outbox = context.read<Outbox?>();
    // Before a window on the site is made: one that cannot read a page
    // is not opened to wait on for ever. (A copy on the phone needs none.)
    final part = _copy == null ? await _device.webView?.call() : null;
    if (!mounted) return;
    if (part != null && part.tooOld) {
      setState(() => _tooOld = part);
      return;
    }
    setState(() {
      _tooOld = null;
      _canRead = true;
    });
    final settings = await ReaderSettings.load(session.store);
    if (!mounted) return;
    final reader = Reader(
      site: _site.view,
      screen: _place,
      settings: settings,
      // Nobody signed in: nothing is asked of the server, and the line
      // says so.
      // Reading a copy on the phone: where the server cannot be reached,
      // what is read is kept to tell it later; and the copy's page says
      // nothing new of the fic for the catalogue.
      fics: () => switch ((session.holdsSignIn, session.api, outbox)) {
        (true, final api?, final outbox?) when _copy != null => OfflineFics(
          api,
          outbox,
          now: now,
        ),
        (true, final api, _) => api,
        _ => null,
      },
      catalogue: () =>
          session.holdsSignIn && _copy == null ? session.api : null,
      openOutside: _outside,
      now: now,
      onSignedOut: session.signedOutElsewhere,
      chapterOnly: _copy != null,
      pacer: _device.pacer,
    );
    _site.view.dialogs = this;
    settings.addListener(_changed);
    reader.addListener(_changed);
    setState(() {
      _settings = settings;
      _reader = reader;
    });
    final kept = Uri.tryParse(_at.value ?? '');
    if (kept != null && isStorySite(kept)) {
      // (Before any place the hoard has: this is where they just were.)
      if (_through.value > 0) _place.goTo(_through.value);
      await reader.open(kept);
    } else {
      await reader.open(widget.address);
    }
    _look();
  }

  void _changed() {
    if (!mounted) return;
    // The page is gone for good: so is the reader, back to where it was
    // opened from. (The app stays.)
    if (_reader?.died ?? false) {
      if (!_left) {
        _left = true;
        _leave();
      }
      return;
    }
    // A line that has something for the reader to do comes by itself:
    // what went wrong, whenever it does; and once in each chapter, as it
    // did in the app before this one, that the fic is not hoarded, that
    // nobody is signed in, that they were taken to where they stopped.
    // Nothing else does: a chapter marked read is not news to someone
    // reading it.
    final chapter = _chapterHere;
    if (chapter != _toldIn) {
      _toldIn = chapter;
      _told.clear();
      _said = null;
      _headroom = 0;
    }
    final line = _reader?.line;
    final news =
        line.runtimeType != _said &&
        switch (line) {
          FailedLine() || SlowLine() => true,
          NotHoardedLine() ||
          SignInLine() ||
          BackWhereLine() => _told.add(line.runtimeType),
          _ => false,
        };
    _said = line.runtimeType;
    setState(() {
      if (news && _menu == _Menu.away) _menu = _Menu.line;
    });
  }

  /// The chapter was touched where nothing on it is pressed: the menu
  /// comes down, or goes away again.
  void _touched() => setState(() {
    _hinting = false;
    if (_adjusting) {
      _adjusting = false;
    } else {
      _menu = _menu == _Menu.open ? _Menu.away : _Menu.open;
    }
  });

  /// A key in place of a touch on the page, for a keyboard (a tablet's,
  /// a Chromebook's) or a remote: M or the menu key brings the menu down,
  /// or puts it away again; Escape puts it away. The keyboard goes into
  /// the menu that came. (Not while something is typed into.)
  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent || typingNow()) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final keys = HardwareKeyboard.instance;
    final plain =
        !keys.isControlPressed && !keys.isAltPressed && !keys.isMetaPressed;
    final toggles =
        (key == LogicalKeyboardKey.keyM && plain) ||
        key == LogicalKeyboardKey.contextMenu;
    final putsAway =
        key == LogicalKeyboardKey.escape && (_menu == _Menu.open || _adjusting);
    if (!toggles && !putsAway) return KeyEventResult.ignored;
    _touched();
    if (_menu == _Menu.open && !_adjusting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _over.traversalDescendants
            .where((node) => node.canRequestFocus)
            .firstOrNull
            ?.requestFocus();
      });
    } else if (!_place.hasKeyboard) {
      // What the keyboard was on went with the menu: back to the chapter.
      _place.takeKeyboard();
    }
    return KeyEventResult.handled;
  }

  /// The reader moved the chapter: they are reading.
  bool _moved(UserScrollNotification moved) {
    if (moved.direction != ScrollDirection.idle &&
        moved.metrics.axis == Axis.vertical &&
        _menu != _Menu.away) {
      setState(() => _menu = _Menu.away);
    } else if (moved.direction != ScrollDirection.idle && _hinting) {
      setState(() => _hinting = false);
    }
    return false;
  }

  /// Looks at the page from now on, while the reader is here.
  void _look() {
    _looking?.cancel();
    _looking = Timer.periodic(_every, (_) => unawaited(_lookNow()));
  }

  Future<void> _lookNow() async {
    // Another reader opened over this one (a second link, from another
    // app): nothing is being read here until that one is closed. Where
    // the reader was is told as it is covered, as when the app is left.
    if (!identical(_open.lastOrNull, this)) {
      if (!_covered) _reader?.leaving();
      _covered = true;
      return;
    }
    _covered = false;
    await _reader?.look();
    if (!mounted) return;
    final at = await _site.view.address();
    if (!mounted) return;
    if (at != null && isStorySite(at)) _at.value = '$at';
    _through.value = (_reader?.showsChapter ?? false) ? _place.through ?? 0 : 0;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_reader != null && _looking == null) _look();
      case AppLifecycleState.inactive:
        // Still in sight (the phone's own panel pulled over it, or the
        // other half of a split screen being typed in): still being
        // read. Where the reader is is told now all the same: this is
        // also the first that is heard of the app being left.
        _reader?.leaving();
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        // Gone from the screen: nothing is being read.
        _looking?.cancel();
        _looking = null;
        _reader?.leaving();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _open.remove(this);
    _page.dispose();
    _over.dispose();
    _looking?.cancel();
    _reader?.leaving();
    _settings?.removeListener(_changed);
    // (Only where a window on the site was ever made.)
    if (_reader != null && identical(_site.view.dialogs, this)) {
      _site.view.dialogs = null;
    }
    _reader?.dispose();
    _place.dispose();
    _at.dispose();
    _through.dispose();
    // What was read shows where the reader goes back to (told once this
    // is over: nothing can be redrawn while the screen is being taken
    // down).
    scheduleMicrotask(_closed.closed);
    scheduleMicrotask(
      () => _bars
        ..ask(null)
        ..hide(false),
    );
    super.dispose();
  }

  void _leave() {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/');
    }
    final onLeft = widget.onLeft;
    if (onLeft != null) unawaited(onLeft());
  }

  /// The phone's back: the text settings or the open menu away first,
  /// then a page back in the site, and out of the reader when there is
  /// none.
  Future<void> _back() async {
    if (_adjusting) {
      setState(() => _adjusting = false);
      return;
    }
    if (_menu == _Menu.open) {
      setState(() => _menu = _Menu.away);
      return;
    }
    final went = await _reader?.back() ?? false;
    if (!went && mounted) _leave();
  }

  /// Opens a link that leaves the fic's site, where the device opens such
  /// things. If nothing does, that is said.
  Future<void> _outside(Uri address) async {
    final words = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _device.openOutside(address);
    } on Exception {
      _warn(messenger, words.readerNoBrowser);
    }
  }

  /// To where the phone's store updates what shows a site's page; in a
  /// browser, on a phone with no store that opens.
  Future<void> _update(WebViewPart part) async {
    final words = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final of = {'id': part.package};
    try {
      await _device.openOutside(
        Uri(scheme: 'market', host: 'details', queryParameters: of),
      );
    } on Exception {
      try {
        await _device.openOutside(
          Uri.https('play.google.com', '/store/apps/details', of),
        );
      } on Exception {
        _warn(messenger, words.readerNoBrowser);
      }
    }
  }

  /// Asks the phone again, and opens the fic if it can now be read.
  Future<void> _tryAgain() async {
    if (_asking) return;
    setState(() => _asking = true);
    try {
      await _start();
    } finally {
      if (mounted) setState(() => _asking = false);
    }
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

  Future<void> _unhoard() async {
    final sure = await confirm(
      context,
      question: AppLocalizations.of(context).confirmUnhoard,
      yes: AppLocalizations.of(context).unhoard,
      loses: true,
    );
    if (sure) await _reader?.unhoard();
  }

  Future<void> _hoardAll(int count) async {
    final reader = _reader;
    if (reader == null) return;
    final chosen = await showDialog<({Shelf shelf, bool everyPage})>(
      context: context,
      builder: (context) => _WhichShelf(count: count, goesOn: reader.goesOn),
    );
    if (chosen == null) return;
    await _reader?.hoardAll(chosen.shelf, everyPage: chosen.everyPage);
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
    final tooOld = _tooOld;
    if (tooOld != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _leave();
        },
        child: OldWebViewPage(
          part: tooOld,
          onUpdate: () => unawaited(_update(tooOld)),
          onTryAgain: _asking ? null : () => unawaited(_tryAgain()),
          onClose: _leave,
        ),
      );
    }
    final reader = _reader;
    final settings = _settings;
    final look = settings?.look ?? const TextLook();
    final paper = PaperColours.of(
      look.paper,
      phoneIsDark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    );
    final chapter = reader?.chapter;
    final showsChapter = reader?.showsChapter ?? true;
    final alone = _alone;
    final adjusting = _adjusting && showsChapter && settings != null;
    // (With nothing to say yet, it is still the way to the menu.)
    final status = reader == null
        ? null
        : _Status(
            line: reader.line,
            out: reader.out,
            busy: reader.busy,
            unhoarded: reader.unhoarded,
            open: _menu == _Menu.open,
            onMenu: () => setState(
              () => _menu = _menu == _Menu.open ? _Menu.away : _Menu.open,
            ),
            onLeave: _leave,
            onHoardIt: () => unawaited(reader.hoardIt()),
            onUndo: () => unawaited(reader.undo()),
            onStartAgain: () => unawaited(reader.startAgain()),
            onTryAgain: reader.tryAgain,
            onNextPage: () => unawaited(reader.nextPage()),
            onHoardAll: () => unawaited(_hoardAll(reader.unhoarded)),
            onStop: reader.stopTurning,
          );
    final items = _Items(
      showsChapter: showsChapter,
      canSwitch: reader?.canSwitch ?? false,
      onUnhoard: reader?.entry == null || reader!.busy ? null : _unhoard,
      hoarded: reader?.entry != null,
      // (Before the chapter is there too: how it is to look can be set
      // while it loads.)
      onAdjust: settings == null
          ? null
          : () => setState(() {
              _adjusting = true;
              _menu = _Menu.away;
            }),
      onSwitch: () {
        setState(() {
          _adjusting = false;
          _menu = _Menu.away;
        });
        unawaited(reader?.switchView());
      },
      onBrowser: _openInBrowser,
      onClose: _leave,
    );
    // The first chapter read on this device, once nothing else is said:
    // how the menu comes. Said once.
    if (alone &&
        chapter != null &&
        !adjusting &&
        _menu == _Menu.away &&
        settings != null &&
        !settings.menuHinted) {
      // (Once this is drawn: what is kept tells whoever listens.)
      settings.hintedMenu();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _menu == _Menu.away) setState(() => _hinting = true);
      });
    }
    // What is over the page: nothing while a chapter is being read.
    final over = adjusting
        ? null
        : alone
        ? switch (_menu) {
            _Menu.away => _hinting ? const _MenuHint() : null,
            _Menu.line => status,
            _Menu.open => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [?status, items],
            ),
          }
        : (_menu == _Menu.open ? items : null);
    // What came over the chapter's top by itself, while the chapter is at
    // its top: the chapter makes room for it. (Not the menu the reader
    // asked for, which they put away again.)
    if (alone && chapter != null && over != null && _menu != _Menu.open) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_place.atTop) return;
        final box = _overBox.currentContext?.findRenderObject();
        final tall = box is RenderBox && box.hasSize ? box.size.height : 0.0;
        if (tall > _headroom) setState(() => _headroom = tall);
      });
    }
    final ground = showsChapter
        ? Color(0xFF000000 | paper.paper)
        : colors.brand;
    // Behind the phone's own bars: the chapter's paper while it is read.
    // (Asked once this is drawn: nothing else can be redrawn meanwhile.)
    final behind = showsChapter ? ground : null;
    // While the chapter is all there is, the phone's own bars are put
    // away too; they are back with the menu, and over a site's page.
    final barsAway =
        showsChapter && chapter != null && alone && over == null && !adjusting;
    if (_bars.asked != behind || _bars.hidden != barsAway) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _bars
            ..ask(behind)
            ..hide(barsAway);
        }
      });
    }
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: Focus(
        focusNode: _page,
        onKeyEvent: _key,
        child: Scaffold(
          backgroundColor: ground,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Over a site's page, what there is to do with it is one
                // press away, along the top, as in the app before this one.
                if (!showsChapter)
                  _SiteRow(
                    canSwitch: reader?.canSwitch ?? false,
                    onBack: () => unawaited(_back()),
                    onSwitch: items.onSwitch,
                    onBrowser: _openInBrowser,
                  ),
                if (!alone) ?status,
                Expanded(
                  child: ClipRect(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Always there, and its size: the page goes on
                        // loading under the chapter drawn out of it.
                        ExcludeSemantics(
                          excluding: showsChapter,
                          child: Listener(
                            onPointerDown: (_) {
                              reader?.touched();
                              // The site's page is the reader's again.
                              if (!showsChapter && _menu == _Menu.open) {
                                setState(() => _menu = _Menu.away);
                              }
                            },
                            child: Semantics(
                              label: words.readerSitePage,
                              container: true,
                              child: _canRead
                                  ? _site.window
                                  : const SizedBox.shrink(),
                            ),
                          ),
                        ),
                        if (showsChapter)
                          Positioned.fill(
                            child: Listener(
                              behavior: HitTestBehavior.opaque,
                              child: reader == null || chapter == null
                                  ? GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      excludeFromSemantics: true,
                                      onTap: _touched,
                                      child: ColoredBox(
                                        color: ground,
                                        child: Center(
                                          child: SaidAsItChanges(
                                            child: Text(
                                              words.readerLoading,
                                              style: TextStyle(
                                                color: Color(
                                                  0xFF000000 | paper.quiet,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  : NotificationListener<
                                      UserScrollNotification
                                    >(
                                      onNotification: _moved,
                                      child: ChapterView(
                                        chapter: chapter,
                                        out: reader.out,
                                        headroom: _headroom,
                                        language: reader.language,
                                        look: look,
                                        place: _place,
                                        onLink: (link) =>
                                            unawaited(reader.follow(link)),
                                        onNext: chapter.next == null
                                            ? null
                                            : () => unawaited(reader.next()),
                                        onPrevious: chapter.previous == null
                                            ? null
                                            : () =>
                                                  unawaited(reader.previous()),
                                        onKudos: reader.offersKudos
                                            ? () =>
                                                  unawaited(reader.goToKudos())
                                            : null,
                                        onLaidOut: reader.laidOut,
                                        onTap: _touched,
                                      ),
                                    ),
                            ),
                          ),
                        // The menu comes down over the page, which stays
                        // where it is under it.
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: Focus(
                            focusNode: _over,
                            child: AnimatedSwitcher(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 180),
                              layoutBuilder: (current, previous) => Stack(
                                alignment: Alignment.topCenter,
                                children: [...previous, ?current],
                              ),
                              transitionBuilder: (child, animation) =>
                                  SlideTransition(
                                    position: Tween(
                                      begin: const Offset(0, -1),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                              // (One thing to a screen reader, with
                              // its parts in the order they are drawn,
                              // and told before the page it is over.
                              // Left among the page's own parts, which
                              // it covers, its parts are told in no
                              // order: the button that closes the menu
                              // half way down it.)
                              child: over == null
                                  ? const SizedBox(width: double.infinity)
                                  : KeyedSubtree(
                                      key: const ValueKey('menu'),
                                      child: Semantics(
                                        container: true,
                                        explicitChildNodes: true,
                                        child: KeyedSubtree(
                                          key: _overBox,
                                          child: over,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (adjusting)
                  TextPanel(
                    look: look,
                    onChanged: (to) => settings.look = to,
                    onClose: () => setState(() => _adjusting = false),
                  ),
              ],
            ),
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

/// How the menu comes, said over the top of the first chapter read.
class _MenuHint extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = HoardColors.of(context);
    return Material(
      color: colors.brand,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: SaidAsItChanges(
            child: Text(
              // (Said as the reader last went: by touch, or by keys.)
              FocusManager.instance.highlightMode ==
                      FocusHighlightMode.traditional
                  ? AppLocalizations.of(context).readerMenuHintKeys
                  : AppLocalizations.of(context).readerMenuHint,
              style: TextStyle(color: colors.onBrand, fontSize: 15),
            ),
          ),
        ),
      ),
    );
  }
}

/// Along the top of a site's page: back, to the reader view, and out to
/// the browser.
class _SiteRow extends StatelessWidget {
  const new({
    required this.canSwitch,
    required this.onBack,
    required this.onSwitch,
    required this.onBrowser,
  });

  final bool canSwitch;
  final VoidCallback onBack;
  final VoidCallback onSwitch;
  final VoidCallback onBrowser;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    final plain = TextButton.styleFrom(
      foregroundColor: colors.onBrand,
      iconColor: colors.onBrand,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 15),
    );
    Widget button(String label, VoidCallback onPressed) =>
        TextButton(style: plain, onPressed: onPressed, child: Text(label));
    // All three on the screen at any size of text: the row goes on to a
    // second line before anything is cut off.
    return Material(
      key: const ValueKey('site row'),
      color: colors.brand,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Wrap(
          children: [
            TextButton.icon(
              style: plain,
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back, size: 20),
              label: Text(words.readerGoBack),
            ),
            if (canSwitch) button(words.readerUseReader, onSwitch),
            button(words.readerOpenBrowser, onBrowser),
          ],
        ),
      ),
    );
  }
}

/// Everything there is to do in the reader, one under another: the menu.
class _Items extends StatelessWidget {
  const new({
    required this.showsChapter,
    required this.canSwitch,
    required this.hoarded,
    required this.onUnhoard,
    required this.onAdjust,
    required this.onSwitch,
    required this.onBrowser,
    required this.onClose,
  });

  final bool showsChapter;
  final bool canSwitch;
  final bool hoarded;
  final VoidCallback? onUnhoard;
  final VoidCallback? onAdjust;
  final VoidCallback onSwitch;
  final VoidCallback onBrowser;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    final plain = TextButton.styleFrom(
      foregroundColor: colors.onBrand,
      disabledForegroundColor: colors.onBrand.withValues(alpha: 0.5),
      iconColor: colors.onBrand,
      disabledIconColor: colors.onBrand.withValues(alpha: 0.5),
      minimumSize: const Size.fromHeight(48),
      alignment: AlignmentDirectional.centerStart,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: const RoundedRectangleBorder(),
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 15),
    );
    Widget item(IconData icon, String label, VoidCallback? onPressed) =>
        TextButton.icon(
          style: plain,
          onPressed: onPressed,
          icon: Icon(icon, size: 22),
          label: Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: Text(label),
          ),
        );
    return Material(
      color: colors.brand,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Divider(
            height: 1,
            thickness: 1,
            color: colors.onBrand.withValues(alpha: 0.2),
          ),
          if (showsChapter)
            item(Icons.text_fields, words.readerAdjust, onAdjust),
          // (Over a site's page these two are in the row along its top.)
          if (canSwitch && showsChapter)
            item(Icons.public, words.readerViewSite, onSwitch),
          if (showsChapter && canSwitch)
            item(Icons.open_in_browser, words.readerOpenBrowser, onBrowser),
          if (hoarded)
            item(Icons.bookmark_remove_outlined, words.unhoard, onUnhoard),
          item(Icons.close, words.readerClose, onClose),
        ],
      ),
    );
  }
}

/// Asks which shelf the fics on a list's page go on. On a list its reader
/// keeps on the site, and not on its last page ([goesOn]), also whether
/// every page after this one is to be hoarded the same way, by itself.
class _WhichShelf extends StatefulWidget {
  const new({required this.count, required this.goesOn});

  /// How many fics are asked about.
  final int count;
  final bool goesOn;

  @override
  State<_WhichShelf> createState() => _WhichShelfState();
}

class _WhichShelfState extends State<_WhichShelf> {
  var _everyPage = false;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return SimpleDialog(
      title: Text(words.readerWhichShelf(widget.count)),
      children: [
        if (widget.goesOn)
          Padding(
            // (Its box in line with the shelves' names under it.)
            padding: const EdgeInsetsDirectional.only(start: 12, end: 24),
            child: Builder(
              builder: (context) => CheckboxListTile(
                value: _everyPage,
                onChanged: (on) => setState(() => _everyPage = on ?? false),
                // (In the letters of the shelves under it.)
                title: Text(
                  words.readerEveryPage,
                  style: DefaultTextStyle.of(context).style,
                ),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
          ),
        for (final shelf in const [
          Shelf.toRead,
          Shelf.reading,
          Shelf.waiting,
          Shelf.finished,
        ])
          SimpleDialogOption(
            onPressed: () =>
                Navigator.of(context)
                    .pop((shelf: shelf, everyPage: _everyPage)),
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
    );
  }
}

/// The one thing to do, on the reader's dark bar: the green the reader's
/// settings mark what is chosen with, in either scheme.
const _action = Color(0xFF237A52);

/// What the hoard has of the page, with the one thing there is to do
/// about it, and the way to everything else.
class _Status extends StatelessWidget {
  const new({
    required this.line,
    required this.out,
    required this.busy,
    required this.unhoarded,
    required this.open,
    required this.onMenu,
    required this.onLeave,
    required this.onHoardIt,
    required this.onUndo,
    required this.onStartAgain,
    required this.onTryAgain,
    required this.onNextPage,
    required this.onHoardAll,
    required this.onStop,
  });

  /// Null: nothing is known of the page yet.
  final ReaderLine? line;

  /// How many chapters of the fic on the page are out, as the reader has
  /// it ([Reader.out]): the end of the chapter says the same number.
  final int? out;
  final bool busy;
  final int unhoarded;

  /// True while the menu is open under it.
  final bool open;
  final VoidCallback onMenu;
  final VoidCallback onLeave;
  final VoidCallback onHoardIt;
  final VoidCallback onUndo;
  final VoidCallback onStartAgain;
  final VoidCallback onTryAgain;
  final VoidCallback onNextPage;
  final VoidCallback onHoardAll;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final colors = HoardColors.of(context);
    String of(int? posted) => posted?.toString() ?? words.readerUnknownCount;
    // How far a list gone through by itself came before it stopped.
    String stoppedAfter(Turned so) => so.pages == 0
        ? words.readerStopped
        : words.readerStoppedAfter(so.fics, so.pages);
    final (String text, String? label, VoidCallback? press) = switch (line) {
      null => ('', null, null),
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
          of(out ?? entry.work.chaptersPosted),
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
      SlowLine() => (words.readerSlow, null, null),
      ListingLine(:final hoarded, :final fics, :final next, :final stopped) => (
        [
          if (stopped != null) stoppedAfter(stopped),
          if (fics == 0)
            words.readerListingNone
          else
            words.readerListing(hoarded, fics),
        ].join(' '),
        unhoarded == 0
            ? (next ? words.readerNextPage : null)
            : hoarded == 0
            ? words.readerHoardAll(unhoarded)
            : words.readerHoardOthers(unhoarded),
        unhoarded == 0 ? onNextPage : onHoardAll,
      ),
      TurningLine(:final soFar) => (
        soFar.pages == 0
            ? words.readerTurningFirst
            : words.readerTurning(soFar.fics, soFar.pages),
        words.readerStop,
        onStop,
      ),
      TurnedLine(:final all) => (
        words.readerTurned(all.fics, all.pages),
        null,
        null,
      ),
      TurnHaltedLine(:final soFar, :final tooOften) => (
        [
          stoppedAfter(soFar),
          if (tooOften)
            words.readerTurnTooOften
          else
            words.readerTurnDidNotCome,
        ].join(' '),
        null,
        null,
      ),
      FailedLine(:final failure) => (
        // (The server's own sentence, where it gave one.)
        words.readerUnreachable(switch (failure) {
          ApiError(signedOut: true) => failureText(words, failure),
          ApiError(:final message) => message,
          Unreachable(:final status?) => words.readerAnswered(status),
          Unreachable() => words.readerNoAnswer,
        }),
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
            end: 4,
            top: 4,
            bottom: 4,
          ),
          child: Row(
            children: [
              Expanded(
                child: SaidAsItChanges(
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
                  // (What stops a list being gone through by itself is
                  // never held back: least of all while it is at it.)
                  onPressed: busy && line is! TurningLine ? null : press,
                  child: Text(label),
                ),
              ],
              IconButton(
                tooltip: open ? words.readerMenuClose : words.readerMenuOpen,
                color: colors.onBrand,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: onMenu,
                icon: Icon(open ? Icons.expand_less : Icons.menu),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// In place of a site's page, reading a fic downloaded to the phone: there
/// is none, only the chapter.
class _NoSitePage extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        AppLocalizations.of(context).readerCopyNoSitePage,
        textAlign: TextAlign.center,
      ),
    ),
  );
}
