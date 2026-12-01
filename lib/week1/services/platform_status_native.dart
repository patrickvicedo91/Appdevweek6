import 'package:flutter/services.dart';

Future<Map<String, String>> readPlatformStatus() async {
  try {
    final result = await const MethodChannel('lpu.campus/device')
        .invokeMapMethod<String, String>('getStatus');
    return result ??
        {
          'Network': 'Unavailable',
          'GPS': 'Unavailable',
          'Storage': 'Unavailable'
        };
  } catch (_) {
    return {
      'Network': 'Unavailable',
      'GPS': 'Unavailable',
      'Storage': 'Unavailable'
    };
  }
}

Future<String> locateDevice() async {
  try {
    return await const MethodChannel('lpu.campus/device')
            .invokeMethod<String>('openLocation') ??
        'Location controls opened';
  } catch (_) {
    return 'Location controls unavailable';
  }
}
