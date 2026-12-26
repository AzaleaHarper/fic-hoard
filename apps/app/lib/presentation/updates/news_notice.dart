import 'package:fic_hoard/domain/updates/fic_news.dart';
import 'package:fic_hoard/generated/app_localizations.dart';

/// The most fics a notification names: a phone cuts a longer one off
/// without saying so.
const mostNamed = 6;

/// The words of the one notification a check ends with: what is new, in
/// one line, and a line for each fic.
({String title, List<String> lines}) newsNotice(
  AppLocalizations words,
  List<FicNews> news,
) {
  // ("and 1 more" takes the line that one would have had.)
  final named = news.length <= mostNamed ? news.length : mostNamed - 1;
  return (
    title: words.noticeTitle(news.length),
    lines: [
      for (final fic in news.take(named))
        switch (fic) {
          (:final title, chapters: 0, key: _, complete: _) =>
            words.noticeComplete(title),
          (:final title, :final chapters, complete: true, key: _) =>
            words.noticeChaptersComplete(title, chapters),
          (:final title, :final chapters, complete: false, key: _) =>
            words.noticeChapters(title, chapters),
        },
      if (news.length > named) words.noticeMore(news.length - named),
    ],
  );
}
