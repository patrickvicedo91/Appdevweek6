import 'package:flutter/material.dart';
import '../utils/app_config.dart';
import 'device_details_view.dart';

class ProfileCard extends StatelessWidget {
  const ProfileCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: Color(0xFFF8E8EC),
              child: Icon(Icons.person_outline, color: lpuMaroon, size: 28),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    studentName,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 2),
                  Text(studentProgram, style: TextStyle(fontSize: 13)),
                  SizedBox(height: 4),
                  Text(
                    schoolName,
                    style: TextStyle(fontSize: 11, color: Colors.black54),
                    softWrap: true,
                  ),
                  SizedBox(height: 2),
                  DeviceDetailsView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
