import 'dart:convert'; // WAJIB: Untuk decode Base64
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'receipt_page.dart';

class CartPage extends StatefulWidget {
  final Map<String, dynamic> initialCart;

  const CartPage({super.key, required this.initialCart});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  late Map<String, dynamic> cart;
  final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final TextEditingController _cashController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    cart = widget.initialCart;
  }

  int get grandTotal {
    int total = 0;
    cart.forEach((key, item) {
      total += (item['price'] as int) * (item['qty'] as int);
    });
    return total;
  }

  // --- LOGIKA BAYAR ---
  Future<void> _processPayment() async {
    int cash = int.tryParse(_cashController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    
    if (cash < grandTotal) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Uang tunai kurang!"), backgroundColor: Colors.red));
      return;
    }

    // Loading Dialog
    showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));

    try {
      // Simpan Transaksi
      DocumentReference orderRef = await FirebaseFirestore.instance.collection('orders').add({
        'total_amount': grandTotal,
        'cash_received': cash,
        'change_amount': cash - grandTotal,
        'payment_method': 'CASH',
        'items': cart.values.toList(), // Item termasuk string base64 yang panjang
        'created_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pop(context); // Tutup Loading
      
      // Kirim sinyal sukses ke Home agar keranjang direset
      Navigator.pop(context, 'success'); 
      
      // Pindah ke Struk
      Navigator.push(context, MaterialPageRoute(builder: (context) => ReceiptPage(
        orderId: orderRef.id,
        total: grandTotal,
        cash: cash,
        change: cash - grandTotal,
        items: cart.values.toList(),
        date: DateTime.now(),
      )));

    } catch (e) {
      Navigator.pop(context); // Tutup Loading
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    var cartList = cart.values.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("KERANJANG PESANAN"), 
        backgroundColor: const Color(0xFF0D47A1), 
        foregroundColor: Colors.white
      ),
      body: Column(
        children: [
          Expanded(
            child: cartList.isEmpty 
              ? const Center(child: Text("Keranjang Kosong"))
              : ListView.separated(
                padding: const EdgeInsets.all(15),
                itemCount: cartList.length,
                separatorBuilder: (c, i) => const Divider(),
                itemBuilder: (context, index) {
                  var item = cartList[index];
                  String id = item['id'];
                  
                  // --- LOGIKA GAMBAR CART (BASE64) ---
                  Widget imageWidget;
                  if (item['image_base64'] != null && item['image_base64'].toString().isNotEmpty) {
                    try {
                       imageWidget = Image.memory(base64Decode(item['image_base64']), fit: BoxFit.cover);
                    } catch (e) {
                       imageWidget = const Icon(Icons.broken_image, color: Colors.grey);
                    }
                  } else {
                    imageWidget = const Icon(Icons.image_not_supported, color: Colors.grey);
                  }

                  return Row(
                    children: [
                      // Tampilkan Gambar
                      Container(
                        width: 60, height: 60,
                        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300)),
                        child: imageWidget,
                      ),
                      const SizedBox(width: 15),
                      
                      // Nama & Harga
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(currencyFormatter.format(item['price']), style: const TextStyle(color: Colors.blue)),
                          ],
                        ),
                      ),

                      // Tombol Qty
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            color: Colors.red,
                            onPressed: () {
                              setState(() {
                                if (item['qty'] > 1) { item['qty']--; } else { cart.remove(id); }
                              });
                            },
                          ),
                          Text("${item['qty']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            color: Colors.green,
                            onPressed: () => setState(() => item['qty']++),
                          ),
                        ],
                      )
                    ],
                  );
                },
              ),
          ),
          
          // Bagian Pembayaran
          Container(
             padding: const EdgeInsets.all(20),
             decoration: const BoxDecoration(
               color: Colors.white, 
               boxShadow: [BoxShadow(blurRadius: 5, color: Colors.black12)]
             ),
             child: Column(
               crossAxisAlignment: CrossAxisAlignment.stretch,
               children: [
                 Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                   const Text("Total Tagihan", style: TextStyle(fontSize: 16)),
                   Text(currencyFormatter.format(grandTotal), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1))),
                 ]),
                 const SizedBox(height: 15),
                 TextField(
                   controller: _cashController,
                   keyboardType: TextInputType.number,
                   decoration: const InputDecoration(
                     labelText: "Uang Cash Diterima", 
                     prefixText: "Rp ",
                     border: OutlineInputBorder(borderRadius: BorderRadius.zero),
                   ),
                 ),
                 const SizedBox(height: 15),
                 SizedBox(
                   height: 50,
                   child: ElevatedButton(
                     style: ElevatedButton.styleFrom(
                       backgroundColor: const Color(0xFF0D47A1),
                       shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero)
                     ),
                     onPressed: cartList.isEmpty ? null : _processPayment,
                     child: const Text("PROSES PEMBAYARAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                   ),
                 )
               ],
             ),
          )
        ],
      ),
    );
  }
}