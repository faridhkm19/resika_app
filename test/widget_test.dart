// Pengujian widget dasar aplikasi

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:resika_app/main.dart';

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // Inisialisasi widget aplikasi
    await tester.pumpWidget(const MyApp());

    // Verifikasi nilai awal counter
    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    // Tekan tombol tambah dan perbarui tampilan
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    // Verifikasi penambahan nilai counter
    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });
}
