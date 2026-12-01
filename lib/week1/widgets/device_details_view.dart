import 'package:flutter/material.dart';
import '../services/device_service.dart';

class DeviceDetailsView extends StatefulWidget {
  const DeviceDetailsView({super.key});
  @override
  State<DeviceDetailsView> createState() => _DeviceDetailsViewState();
}

class _DeviceDetailsViewState extends State<DeviceDetailsView> {
  late final Future<DeviceDetails> _device = DeviceService.read();

  @override
  Widget build(BuildContext context) => FutureBuilder<DeviceDetails>(
        future: _device,
        builder: (context, snapshot) => Text(
          snapshot.data?.label ?? 'Reading device...',
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      );
}
