import 'package:freezed_annotation/freezed_annotation.dart';

part 'steer.freezed.dart';
part 'steer.g.dart';

/// What a reader says about a fic to steer what Discover suggests.
@JsonEnum()
enum Steer { more, less, exclude }

/// What the reader has said about a fic to steer suggestions.
@freezed
abstract class Steering with _$Steering {
  const factory({
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal,

    /// What about the fic "more" or "less" is meant for; empty: all of it.
    @Default(<String>[]) List<String> aspects,
  }) = _Steering;

  factory fromJson(Map<String, dynamic> json) => _$SteeringFromJson(json);
}
