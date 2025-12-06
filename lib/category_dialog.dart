import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

void showAddCategoryDialog(BuildContext context) {
  final nameController = TextEditingController();

  // Kita pakai StatefulBuilder agar bisa update tampilan Loading DI DALAM Dialog
  showDialog(
    context: context,
    barrierDismissible: false, // Dialog gak bisa ditutup kalau klik luar (biar aman)
    builder: (context) {
      bool isLoading = false; // Status loading lokal

      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
            backgroundColor: Colors.white,
            title: Row(
              children: const [
                Icon(Icons.category, color: Color(0xFF0D47A1)),
                SizedBox(width: 10),
                Text("TAMBAH KATEGORI", style: TextStyle(color: Color(0xFF0D47A1), fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Masukkan nama kategori baru untuk menu cafe Anda."),
                const SizedBox(height: 15),
                TextField(
                  controller: nameController,
                  enabled: !isLoading, // Disable input kalau lagi loading
                  decoration: const InputDecoration(
                    labelText: "Nama Kategori",
                    hintText: "Contoh: Makanan Berat",
                    prefixIcon: Icon(Icons.label_important_outline),
                    filled: true,
                    fillColor: Color(0xFFF5F5F5),
                  ),
                ),
              ],
            ),
            actions: [
              // Tombol BATAL
              TextButton(
                onPressed: isLoading ? null : () => Navigator.pop(context),
                child: const Text("BATAL", style: TextStyle(color: Colors.grey)),
              ),
              
              // Tombol SIMPAN
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D47A1),
                  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                onPressed: isLoading ? null : () async {
                  if (nameController.text.trim().isEmpty) {
                    return; // Gak ngapa-ngapain kalau kosong
                  }

                  // 1. Mulai Loading
                  setState(() => isLoading = true);

                  try {
                    // 2. Proses Simpan
                    await FirebaseFirestore.instance.collection('categories').add({
                      'name': nameController.text.trim(),
                      'created_at': FieldValue.serverTimestamp(),
                    });

                    if (!context.mounted) return;
                    
                    // 3. Sukses -> Tutup Dialog
                    Navigator.pop(context);
                    
                    // Tampilkan Info Sukses
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Kategori berhasil disimpan!"),
                        backgroundColor: Colors.green,
                      )
                    );

                  } catch (e) {
                    // 4. Jika Error -> Stop Loading & Munculkan Alert Merah
                    setState(() => isLoading = false);
                    
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text("Gagal Menyimpan"),
                        content: Text("Terjadi kesalahan: $e"),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context), 
                            child: const Text("OK")
                          )
                        ],
                      ),
                    );
                  }
                },
                child: isLoading 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("SIMPAN", style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      );
    },
  );
}