import 'dart:convert'; 
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descController = TextEditingController();
  final _flavorController = TextEditingController(); 

  String? _selectedCategoryId;
  String? _selectedCategoryName;
  
  // Variabel Gambar
  File? _mobileImage;       
  Uint8List? _webImage;     
  String? _base64Image;     
  bool _isLoading = false;

  // --- HELPER: STYLE INPUT KOTAK TAJAM ---
  InputDecoration _inputStyle(String label, IconData icon, {String? hintText}) {
    return InputDecoration(
      labelText: label,
      hintText: hintText,
      prefixIcon: Icon(icon, color: Colors.grey),
      filled: true,
      fillColor: Colors.grey[50], 
      border: const OutlineInputBorder(borderRadius: BorderRadius.zero), 
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: Colors.grey),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: Color(0xFF0D47A1), width: 2), 
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: Colors.red),
      ),
    );
  }

 
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 10),
            Text(title, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("MENGERTI", style: TextStyle(color: Colors.black)),
          )
        ],
      ),
    );
  }

  
  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
    
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery, 
        imageQuality: 30, 
        maxWidth: 600,   
      ); 
      
      if (pickedFile != null) {
        Uint8List imageBytes = await pickedFile.readAsBytes();
        
       
        if (imageBytes.lengthInBytes > 900000) {
           _showErrorDialog("File Terlalu Besar", "Mohon pilih gambar lain yang ukurannya lebih kecil.");
           return;
        }

       
        String base64String = base64Encode(imageBytes);

        setState(() {
          if (kIsWeb) {
            _webImage = imageBytes;
            _mobileImage = null;
          } else {
            _mobileImage = File(pickedFile.path);
            _webImage = null;
          }
          _base64Image = base64String; 
        });
      }
    } catch (e) {
      _showErrorDialog("Gagal Ambil Gambar", "Error: $e");
    }
  }

 
  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return; 

   
    if (_base64Image == null) {
      _showErrorDialog("Gambar Kosong", "Mohon pilih gambar produk terlebih dahulu.");
      return;
    }
    if (_selectedCategoryId == null) {
      _showErrorDialog("Kategori Kosong", "Mohon pilih kategori produk.");
      return;
    }

    setState(() => _isLoading = true);

    try {
    
      List<String> variants = _flavorController.text.split(',').map((e) => e.trim()).toList();
      if (variants.length == 1 && variants[0] == "") variants = []; 

     
      await FirebaseFirestore.instance.collection('products').add({
        'name': _nameController.text.trim(),
        'price': int.parse(_priceController.text),
        'category_id': _selectedCategoryId,
        'category_name': _selectedCategoryName,
        'description': _descController.text.trim(),
        'variants': variants,
        'image_base64': _base64Image, 
        'is_available': true,
        'created_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Menu Berhasil Disimpan!"), backgroundColor: Colors.green)
      );
      Navigator.pop(context); 

    } catch (e) {
      if (mounted) _showErrorDialog("Gagal Menyimpan", "Detail: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget previewWidget;
    if (_webImage != null) {
      previewWidget = Image.memory(_webImage!, fit: BoxFit.cover);
    } else if (_mobileImage != null) {
      previewWidget = Image.file(_mobileImage!, fit: BoxFit.cover);
    } else {
      previewWidget = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.add_a_photo, size: 50, color: Colors.grey),
          SizedBox(height: 10),
          Text("Ketuk untuk ambil gambar", style: TextStyle(color: Colors.grey)),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("TAMBAH MENU BARU", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    border: Border.all(color: Colors.grey),
                  ),
                  child: previewWidget,
                ),
              ),
              const SizedBox(height: 25), // Jarak antar elemen
              
            
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('categories').orderBy('name').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator(color: Color(0xFF0D47A1));
                  }
                  
                  List<DropdownMenuItem<String>> items = [];
                  if (snapshot.data!.docs.isEmpty) {
                     return const Text("Belum ada kategori. Buat dulu di Admin.", style: TextStyle(color: Colors.red));
                  }

                  for (var doc in snapshot.data!.docs) {
                    items.add(DropdownMenuItem(
                      value: doc.id,
                      child: Text(doc['name']),
                      onTap: () => _selectedCategoryName = doc['name'],
                    ));
                  }

                  return DropdownButtonFormField<String>(
                    value: _selectedCategoryId, 
                    items: items, 
                    onChanged: (v) => setState(() => _selectedCategoryId = v),
                    decoration: _inputStyle("Pilih Kategori", Icons.category),
                    validator: (v) => v == null ? "Wajib pilih kategori" : null,
                  );
                },
              ),
              const SizedBox(height: 15),

              // 3. INPUT FORM
              TextFormField(
                controller: _nameController,
                decoration: _inputStyle("Nama Menu", Icons.coffee),
                validator: (val) => val!.isEmpty ? "Nama tidak boleh kosong" : null,
              ),
              const SizedBox(height: 15),

              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputStyle("Harga (Rp)", Icons.attach_money),
                validator: (val) => val!.isEmpty ? "Harga wajib diisi" : null,
              ),
              const SizedBox(height: 15),

              TextFormField(
                controller: _flavorController,
                decoration: _inputStyle(
                  "Varian (Opsional)", 
                  Icons.layers, 
                  hintText: "Contoh: Hot, Ice, Less Sugar"
                ),
              ),
              const SizedBox(height: 15),

              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: _inputStyle("Deskripsi Menu", Icons.description),
              ),
              
              const SizedBox(height: 30),

              // 4. TOMBOL SIMPAN
              SizedBox(
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D47A1), // Biru
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero), // Kotak
                  ),
                  onPressed: _isLoading ? null : _saveProduct,
                  child: _isLoading 
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          CircularProgressIndicator(color: Colors.white),
                          SizedBox(width: 15),
                          Text("SEDANG MENYIMPAN...", style: TextStyle(color: Colors.white)),
                        ],
                      )
                    : const Text(
                        "SIMPAN KE DATABASE", 
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)
                      ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}