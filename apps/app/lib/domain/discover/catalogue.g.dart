// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalogue.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Found _$FoundFromJson(Map<String, dynamic> json) => _Found(
  site: json['site'] as String,
  siteWorkId: json['siteWorkId'] as String,
  url: json['url'] as String,
  title: json['title'] as String,
  complete: json['complete'] as bool,
  chaptersPosted: (json['chaptersPosted'] as num?)?.toInt(),
  chaptersPlanned: (json['chaptersPlanned'] as num?)?.toInt(),
  words: (json['words'] as num?)?.toInt(),
  updatedAt: json['updatedAt'] as String?,
  meta: json['meta'] as Map<String, dynamic>? ?? const <String, dynamic>{},
  shelf: $enumDecodeNullable(
    _$ShelfEnumMap,
    json['shelf'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  signal: $enumDecodeNullable(
    _$SteerEnumMap,
    json['signal'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  aspects:
      (json['aspects'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  hidden: json['hidden'] as bool? ?? false,
);

Map<String, dynamic> _$FoundToJson(_Found instance) => <String, dynamic>{
  'site': instance.site,
  'siteWorkId': instance.siteWorkId,
  'url': instance.url,
  'title': instance.title,
  'complete': instance.complete,
  'chaptersPosted': instance.chaptersPosted,
  'chaptersPlanned': instance.chaptersPlanned,
  'words': instance.words,
  'updatedAt': instance.updatedAt,
  'meta': instance.meta,
  'shelf': _$ShelfEnumMap[instance.shelf],
  'signal': _$SteerEnumMap[instance.signal],
  'aspects': instance.aspects,
  'hidden': instance.hidden,
};

const _$ShelfEnumMap = {
  Shelf.toRead: 'to_read',
  Shelf.reading: 'reading',
  Shelf.waiting: 'waiting',
  Shelf.finished: 'finished',
  Shelf.dropped: 'dropped',
};

const _$SteerEnumMap = {
  Steer.more: 'more',
  Steer.less: 'less',
  Steer.exclude: 'exclude',
};

_Reason _$ReasonFromJson(Map<String, dynamic> json) => _Reason(
  kind: json['kind'] as String,
  tag: json['tag'] as String,
  because: json['because'] as String,
  explicit: json['explicit'] as bool? ?? false,
);

Map<String, dynamic> _$ReasonToJson(_Reason instance) => <String, dynamic>{
  'kind': instance.kind,
  'tag': instance.tag,
  'because': instance.because,
  'explicit': instance.explicit,
};

_Suggestion _$SuggestionFromJson(Map<String, dynamic> json) => _Suggestion(
  work: Found.fromJson(json['work'] as Map<String, dynamic>),
  reasons:
      (json['reasons'] as List<dynamic>?)
          ?.map((e) => Reason.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <Reason>[],
);

Map<String, dynamic> _$SuggestionToJson(_Suggestion instance) =>
    <String, dynamic>{'work': instance.work, 'reasons': instance.reasons};

_Suggestions _$SuggestionsFromJson(Map<String, dynamic> json) => _Suggestions(
  catalogue: (json['catalogue'] as num).toInt(),
  total: (json['total'] as num).toInt(),
  recommendations: (json['recommendations'] as List<dynamic>)
      .map((e) => Suggestion.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$SuggestionsToJson(_Suggestions instance) =>
    <String, dynamic>{
      'catalogue': instance.catalogue,
      'total': instance.total,
      'recommendations': instance.recommendations,
    };

_SearchPage _$SearchPageFromJson(Map<String, dynamic> json) => _SearchPage(
  total: (json['total'] as num).toInt(),
  inLibrary: (json['inLibrary'] as num).toInt(),
  works: (json['works'] as List<dynamic>)
      .map((e) => Found.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$SearchPageToJson(_SearchPage instance) =>
    <String, dynamic>{
      'total': instance.total,
      'inLibrary': instance.inLibrary,
      'works': instance.works,
    };

_Fandom _$FandomFromJson(Map<String, dynamic> json) => _Fandom(
  key: json['key'] as String,
  fandom: json['fandom'] as String,
  works: (json['works'] as num).toInt(),
);

Map<String, dynamic> _$FandomToJson(_Fandom instance) => <String, dynamic>{
  'key': instance.key,
  'fandom': instance.fandom,
  'works': instance.works,
};

_CatalogueName _$CatalogueNameFromJson(Map<String, dynamic> json) =>
    _CatalogueName(
      name: json['name'] as String,
      works: (json['works'] as num).toInt(),
    );

Map<String, dynamic> _$CatalogueNameToJson(_CatalogueName instance) =>
    <String, dynamic>{'name': instance.name, 'works': instance.works};
