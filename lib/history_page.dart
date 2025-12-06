import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'receipt_page.dart'; // Kita reuse halaman struk untuk detail

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  // Format Mata Uang
  final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  
  // Format Tanggal & Jam
  final dateFormatter = DateFormat('dd MMM yyyy');
  final timeFormatter = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Tidak perlu AppBar lagi karena sudah ada di HomeLayout, 
      // tapi kalau mau header khusus bisa pasang Container di body.
      backgroundColor: Colors.white, 
      body: Column(
        children: [
          // Header Sederhana
          Container(
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            color: Colors.white,
            child: const Text(
              "RIWAYAT TRANSAKSI",
              style: TextStyle(
                color: Color(0xFF0D47A1),
                fontWeight: FontWeight.bold,
                fontSize: 18,
                letterSpacing: 1.5,
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1),

          // List Data dari Firebase
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .orderBy('created_at', descending: true) // Urutkan dari yang terbaru
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var docs = snapshot.data!.docs;

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.history, size: 80, color: Colors.grey),
                        SizedBox(height: 10),
                        Text("Belum ada transaksi.", style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(15),
                  itemCount: docs.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    var data = docs[index].data() as Map<String, dynamic>;
                    var docId = docs[index].id;
                    
                    // Convert Timestamp Firebase ke DateTime
                    Timestamp? timestamp = data['created_at'];
                    DateTime dateTime = timestamp != null ? timestamp.toDate() : DateTime.now();

                    int totalAmount = data['total_amount'] ?? 0;
                    List items = data['items'] ?? [];

                    return InkWell(
                      onTap: () {
                        // KLIK UNTUK LIHAT DETAIL STRUK
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ReceiptPage(
                              orderId: docId,
                              total: totalAmount,
                              cash: data['cash_received'] ?? 0,
                              change: data['change_amount'] ?? 0,
                              items: items,
                              date: dateTime,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.grey.shade300),
                          // Tidak ada border radius (Kotak Tajam)
                          boxShadow: [
                            BoxShadow(color: Colors.grey.shade100, blurRadius: 3, offset: const Offset(0, 2))
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Bagian Kiri: Icon & Info Waktu
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  color: const Color(0xFFE3F2FD), // Biru sangat muda
                                  child: const Icon(Icons.receipt_long, color: Color(0xFF0D47A1)),
                                ),
                                const SizedBox(width: 15),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dateFormatter.format(dateTime),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    Text(
                                      timeFormatter.format(dateTime),
                                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "${items.length} Menu Dipesan",
                                      style: const TextStyle(fontSize: 12, color: Colors.black87),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            // Bagian Kanan: Total Harga & Panah
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  currencyFormatter.format(totalAmount),
                                  style: const TextStyle(
                                    color: Color(0xFF0D47A1),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                const Text(
                                  "BERHASIL",
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold
                                  ),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}