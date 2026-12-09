// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'waste_bank.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WasteBank _$WasteBankFromJson(Map<String, dynamic> json) => WasteBank(
  id: json['id'] as String?,
  name: json['name'] as String,
  address: json['address'] as String,
  contactNumber: json['contact_number'] as String?,
  email: json['email'] as String?,
  isOsm: json['is_osm'] as bool? ?? false,
  latitude: json['latitude'] == null
      ? -6.370246
      : _parseCoordinate(json['latitude']),
  longitude: json['longitude'] == null
      ? 106.827516
      : _parseCoordinate(json['longitude']),
);

Map<String, dynamic> _$WasteBankToJson(WasteBank instance) => <String, dynamic>{
  'name': instance.name,
  'address': instance.address,
  'contact_number': instance.contactNumber,
  'email': instance.email,
  'is_osm': instance.isOsm,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
};
