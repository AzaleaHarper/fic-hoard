// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'import_work.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ImportPreview _$ImportPreviewFromJson(Map<String, dynamic> json) =>
    _ImportPreview(
      fresh: (json['new'] as List<dynamic>).map((e) => e as String).toList(),
      have: (json['have'] as List<dynamic>).map((e) => e as String).toList(),
      unsupportedCount: (json['unsupportedCount'] as num).toInt(),
      unsupported: (json['unsupported'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$ImportPreviewToJson(_ImportPreview instance) =>
    <String, dynamic>{
      'new': instance.fresh,
      'have': instance.have,
      'unsupportedCount': instance.unsupportedCount,
      'unsupported': instance.unsupported,
    };

_ImportDone _$ImportDoneFromJson(Map<String, dynamic> json) => _ImportDone(
  added: (json['added'] as num).toInt(),
  already: (json['already'] as num).toInt(),
  unsupportedCount: (json['unsupportedCount'] as num).toInt(),
  unsupported: (json['unsupported'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
);

Map<String, dynamic> _$ImportDoneToJson(_ImportDone instance) =>
    <String, dynamic>{
      'added': instance.added,
      'already': instance.already,
      'unsupportedCount': instance.unsupportedCount,
      'unsupported': instance.unsupported,
    };
