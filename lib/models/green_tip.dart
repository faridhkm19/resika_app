class GreenTip {
  final String id;
  final String title;
  final String category;
  final String imageUrl;
  final int readTimeMinutes;
  final String description;
  final List<String> steps;

  GreenTip({
    required this.id,
    required this.title,
    required this.category,
    required this.imageUrl,
    required this.readTimeMinutes,
    required this.description,
    required this.steps,
  });
}

// Data dummy tips edukasi lingkungan untuk tampilan UI
final List<GreenTip> dummyGreenTips = [
  GreenTip(
    id: 't1',
    title: 'Membuat Kompos dari Sisa Dapur',
    category: 'Gaya Hidup',
    imageUrl: 'https://images.unsplash.com/photo-1595272661330-8488e00d832e?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
    readTimeMinutes: 5,
    description: 'Banyak sisa makanan di dapur yang berakhir di tempat sampah. Padahal, sisa sayuran, buah, dan ampas kopi bisa diubah menjadi pupuk kompos yang menyuburkan tanamanmu sekaligus mengurangi limbah organik di tempat pembuangan akhir.',
    steps: [
      'Siapkan wadah tertutup yang memiliki lubang udara kecil.',
      'Masukkan sisa sayur, kulit buah, dan ampas kopi (bahan hijau).',
      'Tambahkan daun kering atau serbuk gergaji (bahan cokelat).',
      'Aduk rata setiap minggu dan jaga kelembabannya.',
      'Dalam 4-6 minggu, kompos hitam dan gembur siap digunakan!',
    ],
  ),
  GreenTip(
    id: 't2',
    title: 'Mengurangi Plastik Sekali Pakai',
    category: 'Plastik',
    imageUrl: 'https://images.unsplash.com/photo-1610420786526-9aeb00cefb73?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
    readTimeMinutes: 3,
    description: 'Plastik sekali pakai adalah salah satu penyumbang sampah terbesar di lautan. Dengan langkah kecil setiap harinya, kita bisa mengurangi jejak plastik kita secara drastis tanpa repot.',
    steps: [
      'Selalu bawa tas kain lipat saat bepergian atau belanja.',
      'Gunakan botol minum yang bisa dipakai ulang (tumbler).',
      'Tolak sedotan plastik saat memesan minuman di luar.',
      'Bawa wadah makan sendiri jika ingin membeli makanan bungkus.',
    ],
  ),
  GreenTip(
    id: 't3',
    title: 'Hemat Listrik di Rumah',
    category: 'Energi',
    imageUrl: 'https://images.unsplash.com/photo-1544839649-74d6c46a67f0?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
    readTimeMinutes: 4,
    description: 'Menghemat energi bukan hanya membantu menjaga kelestarian bumi dan mengurangi emisi karbon, tetapi juga dapat menurunkan tagihan listrik bulanan di rumah Anda secara signifikan.',
    steps: [
      'Matikan lampu di ruangan yang tidak digunakan pada siang hari.',
      'Cabut colokan alat elektronik (seperti charger) bila tidak dipakai.',
      'Atur suhu AC tidak terlalu dingin, idealnya 24-25°C.',
      'Ganti bohlam lama dengan lampu LED yang jauh lebih hemat energi.',
    ],
  ),
];
