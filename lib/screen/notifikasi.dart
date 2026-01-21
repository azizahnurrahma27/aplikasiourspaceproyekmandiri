import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class NotifikasiScreen extends StatelessWidget {
  const NotifikasiScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Notifikasi & Saran'),
        backgroundColor: Color(0xFFFF6B88),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('transactions')
            .orderBy('tanggal', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Terjadi kesalahan'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          // Calculate financial metrics
          double totalPemasukan = 0;
          double totalPengeluaran = 0;
          Map<String, double> kategoriPengeluaran = {};

          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            if (data['jenis'] == 'Pemasukan') {
              totalPemasukan += (data['jumlah'] ?? 0).toDouble();
            } else {
              totalPengeluaran += (data['jumlah'] ?? 0).toDouble();
              // Track spending by category if exists
              final kategori = data['kategori'] ?? 'Lainnya';
              kategoriPengeluaran[kategori] =
                  (kategoriPengeluaran[kategori] ?? 0) + (data['jumlah'] ?? 0);
            }
          }

          final notifications = _generateNotifications(
            totalPemasukan: totalPemasukan,
            totalPengeluaran: totalPengeluaran,
            kategoriPengeluaran: kategoriPengeluaran,
          );

          return ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notif = notifications[index];
              return Card(
                elevation: 2,
                margin: EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: notif.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(notif.icon, color: notif.color),
                  ),
                  title: Text(notif.title),
                  subtitle: Text(notif.message),
                  trailing: Icon(Icons.chevron_right, color: Colors.grey),
                ),
              );
            },
          );
        },
      ),
    );
  }

  List<FinancialNotification> _generateNotifications({
    required double totalPemasukan,
    required double totalPengeluaran,
    required Map<String, double> kategoriPengeluaran,
  }) {
    final notifications = <FinancialNotification>[];

    // Calculate spending ratio
    final spendingRatio = totalPengeluaran / totalPemasukan;

    // Add notifications based on financial status
    if (spendingRatio > 0.7) {
      notifications.add(FinancialNotification(
        icon: Icons.warning,
        color: Colors.orange,
        title: 'Peringatan Pengeluaran',
        message:
            'Pengeluaran Anda sudah mencapai ${(spendingRatio * 100).toStringAsFixed(1)}% dari pemasukan. Sebaiknya kurangi pengeluaran non-esensial.',
      ));
    }

    if (spendingRatio < 0.5) {
      notifications.add(FinancialNotification(
        icon: Icons.thumb_up,
        color: Colors.green,
        title: 'Pengelolaan Baik',
        message:
            'Anda berhasil menjaga pengeluaran di bawah 50% dari pemasukan. Pertimbangkan untuk menabung atau investasi.',
      ));
    }

    // Find highest spending category
    if (kategoriPengeluaran.isNotEmpty) {
      var maxCategory = kategoriPengeluaran.entries
          .reduce((a, b) => a.value > b.value ? a : b);

      notifications.add(FinancialNotification(
        icon: Icons.insights,
        color: Colors.blue,
        title: 'Analisis Pengeluaran',
        message:
            'Pengeluaran terbesar: ${maxCategory.key} (${NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0).format(maxCategory.value)})',
      ));
    }

    // Add savings suggestion if spending is high
    if (totalPemasukan > 0 && spendingRatio > 0.8) {
      notifications.add(FinancialNotification(
        icon: Icons.savings,
        color: Colors.purple,
        title: 'Saran Tabungan',
        message:
            'Tingkat pengeluaran tinggi. Targetkan menyisihkan minimal 20% pendapatan untuk tabungan.',
      ));
    }

    return notifications;
  }
}

class FinancialNotification {
  final IconData icon;
  final Color color;
  final String title;
  final String message;

  FinancialNotification({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });
}
