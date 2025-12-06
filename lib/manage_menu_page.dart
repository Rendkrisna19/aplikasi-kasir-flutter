import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'add_product_page.dart';
import 'edit_product_page.dart';
import 'category_dialog.dart';

class ManageMenuPage extends StatelessWidget {
  const ManageMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    // Fungsi Hapus Produk
    void deleteProduct(String id, String name) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Hapus Menu?"),
          content: Text("Anda yakin ingin menghapus '$name'? Data tidak bisa dikembalikan."),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await FirebaseFirestore.instance.collection('products').doc(id).delete();
                if (context.mounted) {
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Menu dihapus.")));
                }
              },
              child: const Text("Hapus", style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      // Floating Button untuk Tambah Cepat
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: "btnCat",
            onPressed: () => showAddCategoryDialog(context),
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF0D47A1),
            label: const Text("Kategori Baru"),
            icon: const Icon(Icons.category),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: "btnProd",
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AddProductPage())),
            backgroundColor: const Color(0xFF0D47A1),
            label: const Text("Tambah Menu"),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('products').orderBy('created_at', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Belum ada menu yang ditambahkan."));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(15),
            itemCount: snapshot.data!.docs.length,
            separatorBuilder: (c, i) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
              String base64Img = data['image_base64'] ?? '';

              // Render Gambar Kecil
              Widget leadingImg;
              if (base64Img.isNotEmpty) {
                try {
                  leadingImg = Image.memory(base64Decode(base64Img), fit: BoxFit.cover, width: 60, height: 60);
                } catch (e) {
                  leadingImg = const Icon(Icons.broken_image, size: 40);
                }
              } else {
                leadingImg = const Icon(Icons.image, size: 40);
              }

              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(10),
                  leading: Container(
                    width: 60, height: 60, 
                    color: Colors.grey[100], 
                    child: leadingImg
                  ),
                  title: Text(data['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("${data['category_name'] ?? '-'} \n${currencyFormatter.format(data['price'])}"),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Tombol Edit
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (context) => EditProductPage(productId: doc.id, data: data)
                          ));
                        },
                      ),
                      // Tombol Hapus
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => deleteProduct(doc.id, data['name']),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}