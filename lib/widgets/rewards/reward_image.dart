import '../../config.dart';

/// Mengubah URL gambar eksternal menjadi URL proxy Django.
///
/// Tujuannya agar gambar berasal dari domain backend yang sama dan tidak
/// terhalang CORS/hotlink dari host gambar aslinya.
String rewardImageUrl(String rawUrl) {
  final raw = rawUrl.trim();
  if (raw.isEmpty) {
    return '';
  }

  if (raw.contains('/reward-api/v1/image-proxy/')) {
    return raw;
  }

  final base = apiBaseUrl.endsWith('/')
      ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
      : apiBaseUrl;
  final proxy = Uri.parse('$base/reward-api/v1/image-proxy/');
  return proxy.replace(queryParameters: {'url': raw}).toString();
}
