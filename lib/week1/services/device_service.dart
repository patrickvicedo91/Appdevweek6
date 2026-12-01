import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DeviceDetails {
  const DeviceDetails(this.name, this.system);
  final String name;
  final String system;
  String get label => '$name · $system';
}

class DeviceService {
  static const channel = MethodChannel('lpu.campus/device');
  static Future<DeviceDetails> read() async {
    if (kIsWeb) {
      return DeviceDetails('Web browser', defaultTargetPlatform.name);
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      return DeviceDetails('Computer', defaultTargetPlatform.name);
    }
    try {
      final data = await channel.invokeMapMethod<String, dynamic>('getDevice');
      if (data == null) {
        return const DeviceDetails('Device unavailable', 'Unknown');
      }
      final manufacturer = data['manufacturer'] as String? ?? '';
      final model = data['model'] as String? ?? '';
      final name = model.toLowerCase().startsWith(manufacturer.toLowerCase())
          ? model
          : '$manufacturer $model';
      return DeviceDetails(name.trim(), 'Android ${data['release']}');
    } on PlatformException {
      return const DeviceDetails('Device unavailable', 'Unknown');
    } on MissingPluginException {
      return const DeviceDetails('Device unavailable', 'Unknown');
    }
  }
}
