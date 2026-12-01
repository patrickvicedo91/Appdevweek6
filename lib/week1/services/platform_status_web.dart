// Browser-only implementation for the conditional web platform service.
// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

Future<Map<String, String>> readPlatformStatus() async {
  var storage = 'Unavailable';
  try {
    const key = 'lpu_storage_probe';
    html.window.localStorage[key] = 'check';
    storage =
        html.window.localStorage[key] == 'check' ? 'Writable' : 'Unavailable';
    html.window.localStorage.remove(key);
  } catch (_) {}
  return {
    'Network':
        html.window.navigator.onLine == true ? 'Browser online' : 'Offline',
    'GPS': 'Tap to locate',
    'Storage': storage,
  };
}

Future<String> locateDevice() async {
  try {
    final position = await html.window.navigator.geolocation.getCurrentPosition(
      enableHighAccuracy: true,
      timeout: const Duration(seconds: 15),
    );
    final latitude = position.coords?.latitude;
    final longitude = position.coords?.longitude;
    if (latitude == null || longitude == null) return 'Location unavailable';
    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  } catch (_) {
    return 'Location unavailable or permission denied';
  }
}
