import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'import_work.freezed.dart';
part 'import_work.g.dart';

/// One fic of a list being brought into a hoard. A list of links has only
/// [work]; another Fic Hoard's export also says where the reader was.
@freezed
abstract class ImportWork with _$ImportWork {
  const factory({
    required WorkRef work,
    Shelf? status,
    int? chapter,
    int? rating,
    String? note,

    /// What the place it comes from knew about the fic (the `WorkMeta`
    /// shape of `packages/core`).
    Map<String, dynamic>? meta,
  }) = _ImportWork;
}

/// What bringing a list in would do: which of its fics are new to the
/// hoard and which are in it (each as `site:id`), and the links in it that
/// are not fics on a site the server knows.
@freezed
abstract class ImportPreview with _$ImportPreview {
  const factory({
    @JsonKey(name: 'new') required List<String> fresh,
    required List<String> have,
    required int unsupportedCount,

    /// The first fifty of them.
    required List<String> unsupported,
  }) = _ImportPreview;

  factory fromJson(Map<String, dynamic> json) => _$ImportPreviewFromJson(json);
}

/// What bringing a list in did.
@freezed
abstract class ImportDone with _$ImportDone {
  const factory({
    required int added,
    required int already,
    required int unsupportedCount,
    required List<String> unsupported,
  }) = _ImportDone;

  factory fromJson(Map<String, dynamic> json) => _$ImportDoneFromJson(json);
}
