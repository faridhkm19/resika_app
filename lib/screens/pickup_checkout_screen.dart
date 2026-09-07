import 'package:flutter/material.dart';

import '../widgets/resika_page_header.dart';

// Layar proses checkout dan peninjauan akhir pesanan penjemputan
class PickupCheckoutScreen extends StatelessWidget {
  const PickupCheckoutScreen({
    super.key,
    required this.selectedWasteItems,
    required this.wastePhotoUrls,
    required this.address,
    required this.phoneNumber,
    required this.selectedDate,
    required this.selectedTime,
    this.message = '',
  });

  final Map<String, String> selectedWasteItems;
  final List<String>        wastePhotoUrls;
  final String              address;
  final String              phoneNumber;
  final DateTime            selectedDate;
  final TimeOfDay           selectedTime;
  final String              message;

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
                title: 'Pick up',
                onBackPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const Expanded(
              child: Center(
                child: Text(
                  'Pickup Checkout — coming soon',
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
