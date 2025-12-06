import 'dart:convert'; // WAJIB: Untuk decode Base64
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'cart_page.dart'; // Pastikan import ini ada

class HomeCashierPage extends StatefulWidget {
  const HomeCashierPage({super.key});

  @override
  State<HomeCashierPage> createState() => _HomeCashierPageState();
}

class _HomeCashierPageState extends State<HomeCashierPage> {
  // Variabel Keranjang
  // Struktur: { 'id_produk': { 'name': '...', 'price': 1000, 'qty': 1, 'image_base64': '...' } }
  Map<String, Map<String, dynamic>> cart = {};

  // Format Rupiah
  final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  // --- FUNGSI TAMBAH KE CART (DATA BASE64) ---
  void addToCart(DocumentSnapshot doc) {
    setState(() {
      String id = doc.id;
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      // Ambil string base64 dengan aman (handle jika null)
      String imgBase64 = data.containsKey('image_base64') ? data['image_base64'] : '';

      if (cart.containsKey(id)) {
        cart[id]!['qty'] += 1;
      } else {
        cart[id] = {
          'id': id,
          'name': data['name'],
          'price': data['price'],
          'image_base64': imgBase64, // Simpan string panjang ini ke cart
          'qty': 1,
        };
      }
    });
    
    // Feedback Snack Bar
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("${doc['name']} ditambahkan"), 
        duration: const Duration(milliseconds: 500),
        backgroundColor: const Color(0xFF0D47A1),
      ),
    );
  }

  // --- WIDGET HELPER: RENDER GAMBAR DARI BASE64 ---
  Widget _buildProductImage(String? base64String) {
    if (base64String == null || base64String.isEmpty) {
      return Container(
        color: Colors.grey[200],
        child: const Center(child: Icon(Icons.image_not_supported, size: 40, color: Colors.grey)),
      );
    }
    
    try {
      // Decode string menjadi gambar memory
      return Image.memory(
        base64Decode(base64String),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const Center(child: Icon(Icons.broken_image, size: 40, color: Colors.grey));
        },
      );
    } catch (e) {
      return const Center(child: Icon(Icons.error, size: 40, color: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Hitung Total Item & Harga untuk Floating Bar
    int totalItems = 0;
    int totalPrice = 0;
    cart.forEach((key, value) {
      totalItems += (value['qty'] as int);
      totalPrice += (value['price'] as int) * (value['qty'] as int);
    });

    return Scaffold(
      body: Column(
        children: [
          // 1. Header Pencarian
          Container(
            padding: const EdgeInsets.all(15),
            color: Colors.white,
            child: TextField(
              decoration: InputDecoration(
                hintText: "Cari menu...",
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(0), // Kotak
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // 2. Grid Produk
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .where('is_available', isEqualTo: true)
                  // .orderBy('created_at', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                var docs = snapshot.data!.docs;
                
                if (docs.isEmpty) {
                  return const Center(child: Text("Belum ada menu. Silakan input di Admin."));
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(10),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, 
                    childAspectRatio: 0.70, // Rasio tinggi lebar kartu
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var data = docs[index];
                    Map<String, dynamic> productData = data.data() as Map<String, dynamic>;
                    
                    // Ambil base64 aman
                    String base64Img = productData.containsKey('image_base64') ? productData['image_base64'] : '';

                    return GestureDetector(
                      onTap: () => addToCart(data),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.grey.shade300),
                          boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 5)],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // --- GAMBAR (MEMORY) ---
                            Expanded(
                              child: _buildProductImage(base64Img),
                            ),
                            
                            // Info Menu
                            Padding(
                              padding: const EdgeInsets.all(10.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    productData['name'],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    currencyFormatter.format(productData['price']),
                                    style: const TextStyle(color: Color(0xFF0D47A1), fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                            
                            // Tombol Tambah
                            Container(
                              color: const Color(0xFF0D47A1),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: const Center(
                                child: Text("TAMBAH", 
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)
                                ),
                              ),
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

      // 3. Floating Bar Bawah
      bottomNavigationBar: totalItems > 0 
        ? Container(
            padding: const EdgeInsets.all(15),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey, width: 0.5)),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("$totalItems Menu di Keranjang", style: const TextStyle(color: Colors.black54)),
                    Text(currencyFormatter.format(totalPrice), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1))),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    // Pindah ke Cart Page membawa data Cart
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CartPage(initialCart: cart),
                      ),
                    );

                    // Jika sukses bayar, kosongkan keranjang
                    if (result == 'success') {
                      setState(() => cart.clear());
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D47A1),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                  ),
                  icon: const Icon(Icons.shopping_bag_outlined, color: Colors.white),
                  label: const Text("LIHAT PESANAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                )
              ],
            ),
          )
        : null,
    );
  }
}