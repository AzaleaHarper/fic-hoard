import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/series.dart';

/// The part of a series that comes after one the reader has finished.
class NextPart {
  const new({
    required this.after,
    required this.part,
    required this.position,
    this.hoarded,
    this.found,
  });

  /// The part they finished.
  final Entry after;

  /// Its place in the series.
  final SeriesPart part;

  /// Which part comes next.
  final int position;

  /// The next part, when it is in the hoard, to be read.
  final Entry? hoarded;

  /// The next part, when it is not in the hoard and the catalogue has it.
  /// With neither, nobody on this server has seen it: there may be none.
  final Found? found;

  /// The same for the same step of the same series.
  String get key => '${after.key} ${part.id}';
}
