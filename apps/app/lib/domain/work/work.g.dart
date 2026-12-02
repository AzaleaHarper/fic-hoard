// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'work.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Work _$WorkFromJson(Map<String, dynamic> json) => _Work(
  site: json['site'] as String,
  siteWorkId: json['siteWorkId'] as String,
  url: json['url'] as String,
  readUrl: json['readUrl'] as String,
  title: json['title'] as String,
  complete: json['complete'] as bool,
  chaptersPosted: (json['chaptersPosted'] as num?)?.toInt(),
  chaptersPlanned: (json['chaptersPlanned'] as num?)?.toInt(),
  words: (json['words'] as num?)?.toInt(),
  updatedAt: json['updatedAt'] as String?,
  observedAt: json['observedAt'] as String?,
  meta: json['meta'] as Map<String, dynamic>? ?? const <String, dynamic>{},
);

Map<String, dynamic> _$WorkToJson(_Work instance) => <String, dynamic>{
  'site': instance.site,
  'siteWorkId': instance.siteWorkId,
  'url': instance.url,
  'readUrl': instance.readUrl,
  'title': instance.title,
  'complete': instance.complete,
  'chaptersPosted': instance.chaptersPosted,
  'chaptersPlanned': instance.chaptersPlanned,
  'words': instance.words,
  'updatedAt': instance.updatedAt,
  'observedAt': instance.observedAt,
  'meta': instance.meta,
};
