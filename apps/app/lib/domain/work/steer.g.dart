// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'steer.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Steering _$SteeringFromJson(Map<String, dynamic> json) => _Steering(
  signal: $enumDecodeNullable(
    _$SteerEnumMap,
    json['signal'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  aspects:
      (json['aspects'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
);

Map<String, dynamic> _$SteeringToJson(_Steering instance) => <String, dynamic>{
  'signal': _$SteerEnumMap[instance.signal],
  'aspects': instance.aspects,
};

const _$SteerEnumMap = {
  Steer.more: 'more',
  Steer.less: 'less',
  Steer.exclude: 'exclude',
};
