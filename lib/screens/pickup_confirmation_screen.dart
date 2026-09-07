import 'package:flutter/material.dart';

import '../widgets/resika_page_header.dart';

// Layar konfirmasi persetujuan rincian penjemputan sampah
class PickupConfirmationScreen extends StatelessWidget {
  const PickupConfirmationScreen({
    super.key,
    required this.selectedWasteItems,
    required this.wastePhotoUrls,
    required this.address,
    required this.phoneNumber,
    required this.selectedDate,
    required this.selectedTime,
    required this.vehicleType,
    required this.vehiclePrice,
    required this.paymentMethod,
    this.message = '',
  });

  final Map<String, String> selectedWasteItems;
  final List<String>        wastePhotoUrls;
  final String              address;
  final String              phoneNumber;
  final DateTime            selectedDate;
  final TimeOfDay           selectedTime;
  final String              message;
  final String              vehicleType;
  final int                 vehiclePrice;
  final String              paymentMethod;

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
                  'Pickup Confirmation — coming soon',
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
