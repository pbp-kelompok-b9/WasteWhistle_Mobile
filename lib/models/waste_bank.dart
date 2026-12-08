import 'package:json_annotation/json_annotation.dart';

part 'waste_bank.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class WasteBank {
  const WasteBank({
    this.id,
    required this.name,
    required this.address,
    this.contactNumber,
    this.email,
    this.isOsm = false,
    this.latitude = defaultLatitude,
    this.longitude = defaultLongitude,
  });

  static const double defaultLatitude = -6.370246;
  static const double defaultLongitude = 106.827516;

  factory WasteBank.fromJson(Map<String, dynamic> json) =>
      _$WasteBankFromJson(json);

  /// Django's UUID primary key is represented as its string form.
  @JsonKey(includeToJson: false)
  final String? id;

  final String name;
  final String address;
  final String? contactNumber;
  final String? email;

  @JsonKey(defaultValue: false)
  final bool isOsm;

  @JsonKey(defaultValue: defaultLatitude, fromJson: _parseCoordinate)
  final double latitude;

  @JsonKey(defaultValue: defaultLongitude, fromJson: _parseCoordinate)
  final double longitude;

  Map<String, dynamic> toJson() => _$WasteBankToJson(this);
}

double _parseCoordinate(Object? value) =>
    value is num ? value.toDouble() : double.parse(value.toString());
