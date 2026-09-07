import 'package:flutter/material.dart';

import '../widgets/resika_page_header.dart';

// Layar informasi dan artikel edukasi tips lingkungan hidup hijau
class GreenTipsScreen extends StatelessWidget {
  const GreenTipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: ResikaPageHeader(
                title: 'Tips Hijau',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const Expanded(
              child: Center(
                child: Text(
                  'Tips Hijau Segera Hadir',
                  style: TextStyle(fontSize: 16, color: Color(0xFF888888)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
