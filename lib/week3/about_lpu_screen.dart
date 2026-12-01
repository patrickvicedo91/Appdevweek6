import 'package:flutter/material.dart';

import '../utils/app_constants.dart';

class AboutLpuScreen extends StatelessWidget {
  const AboutLpuScreen({super.key});

  Widget _block(String title, String body) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: lpuMaroon)),
            const SizedBox(height: 6),
            Text(body),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('About LPU')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          _block('Mission',
              'To provide quality, globally relevant education that develops competent, ethical, and service-oriented graduates.'),
          _block('Vision',
              'A leading university recognised for academic excellence, innovation, and social responsibility.'),
          _block('Core Values', 'Excellence • Integrity • Service • Leadership • Respect'),
        ]),
      );
}
