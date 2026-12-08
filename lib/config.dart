import 'package:material_ui/material_ui.dart';

const Color appBackgroundColor = Color(0xfff4f8f5);

const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8000',
);

const String educationApiPrefix = '/education-api/v1';
