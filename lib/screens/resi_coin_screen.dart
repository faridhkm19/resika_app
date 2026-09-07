import 'package:flutter/material.dart';

import '../widgets/resika_page_header.dart';

// Layar perolehan dan penukaran poin reward ResiCoins
class ResiCoinScreen extends StatelessWidget {
  const ResiCoinScreen({super.key});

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
                title: 'ResiCoins',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const Expanded(
              child: Center(
                child: Text(
                  'ResiCoins Segera Hadir',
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
