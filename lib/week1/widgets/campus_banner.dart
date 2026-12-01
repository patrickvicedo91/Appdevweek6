import 'package:flutter/material.dart';
import '../utils/app_config.dart';

class CampusBanner extends StatelessWidget {
  const CampusBanner({super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: double.infinity,
          height: MediaQuery.sizeOf(context).width < 600 ? 230 : 270,
          child: Stack(fit: StackFit.expand, children: [
            Image.asset('assets/images/campus_cover.jpg',
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.15),
                errorBuilder: (_, error, stack) =>
                    const ColoredBox(color: Color(0xFF44222B))),
            const DecoratedBox(
                decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xE62B1018),
                  Color(0x998D182B),
                  Color(0x22202020)
                ],
                stops: [0, 0.6, 1],
              ),
            )),
            Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                        padding: const EdgeInsets.all(5),
                        child: Image.asset('assets/images/lpu_logo_transparent.png',
                            width: 46, height: 46)),
                    const SizedBox(height: 16),
                    const Text('LPU Smart Campus Dashboard',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            height: 1.15,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    const Text('LPU - CAVITE · Patrick Vicedo',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                )),
            const Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                    height: 4,
                    width: double.infinity,
                    child: ColoredBox(color: lpuMaroon))),
          ]),
        ),
      );
}
