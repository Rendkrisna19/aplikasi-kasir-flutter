import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class EditProductPage extends StatefulWidget {
  final String productId;
  final Map<String, dynamic> data;

  const EditProductPage({super.key, required this.productId, required this.data});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _descController;
  late TextEditingController _flavorController;

  String? _selectedCategoryId;
  String? _selectedCategoryName;
  
  // Variabel Gambar
  Uint8List? _newWebImage;
  File? _newMobileImage;
  String? _base64Image;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.data['name']);
    _priceController = TextEditingController(text: widget.data['price'].toString());
    _descController = TextEditingController(text: widget.data['description']);
    
    List variants = widget.data['variants'] ?? [];
    _flavorController = TextEditingController(text: variants.join(', '));

    _selectedCategoryId = widget.data['category_id'];
    _selectedCategoryName = widget.data['category_name'];
    _base64Image = widget.data['image_base64']; 
  }

  // --- FUNGSI GANTI GAMBAR ---
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery, 
      imageQuality: 30, 
      maxWidth: 600
    ); 
    
    if (pickedFile != null) {
      Uint8List imageBytes = await pickedFile.readAsBytes();
      
      if (imageBytes.lengthInBytes > 900000) {
         if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text("Gambar terlalu besar! Maksimal 900KB."), backgroundColor: Colors.red)
           );
         }
         return;
      }

      setState(() {
        if (kIsWeb) {
          _newWebImage = imageBytes;
        } else {
          _newMobileImage = File(pickedFile.path);
        }
        _base64Image = base64Encode(imageBytes); 
      });
    }
  }

  // --- FUNGSI UPDATE DATA ---
  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      List<String> variants = _flavorController.text.split(',').map((e) => e.trim()).toList();
      if (variants.length == 1 && variants[0] == "") variants = [];

      await FirebaseFirestore.instance.collection('products').doc(widget.productId).update({
        'name': _nameController.text.trim(),
        'price': int.parse(_priceController.text),
        'category_id': _selectedCategoryId,
        'category_name': _selectedCategoryName,
        'description': _descController.text.trim(),
        'variants': variants,
        'image_base64': _base64Image,
        'updated_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pop(context); 
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Menu Berhasil Diperbarui!"), backgroundColor: Colors.green)
      );

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal update: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- PERBAIKAN: Input Style bisa terima hintText ---
  InputDecoration _inputStyle(String label, IconData icon, {String? hintText}) {
    return InputDecoration(
      labelText: label,
      hintText: hintText, // TAMBAHAN: Sekarang bisa terima hint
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
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget imageWidget;
    if (_newWebImage != null) {
      imageWidget = Image.memory(_newWebImage!, fit: BoxFit.cover);
    } else if (_newMobileImage != null) {
      imageWidget = Image.file(_newMobileImage!, fit: BoxFit.cover);
    } else if (_base64Image != null && _base64Image!.isNotEmpty) {
      try {
        imageWidget = Image.memory(base64Decode(_base64Image!), fit: BoxFit.cover);
      } catch (e) {
        imageWidget = const Icon(Icons.broken_image, size: 50, color: Colors.grey);
      }
    } else {
      imageWidget = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
          Text("Ketuk ganti foto", style: TextStyle(color: Colors.grey, fontSize: 12))
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("EDIT MENU", style: TextStyle(fontWeight: FontWeight.bold)),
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
              // 1. PREVIEW GAMBAR
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200, 
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    border: Border.all(color: Colors.grey),
                  ),
                  child: imageWidget,
                ),
              ),
              const SizedBox(height: 25),
              
              // 2. DROPDOWN KATEGORI
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('categories').orderBy('name').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator(color: Color(0xFF0D47A1));
                  }
                  
                  List<DropdownMenuItem<String>> items = [];
                  for (var doc in snapshot.data!.docs) {
                    items.add(DropdownMenuItem(
                      value: doc.id, 
                      child: Text(doc['name']), 
                      onTap: () => _selectedCategoryName = doc['name']
                    ));
                  }
                  
                  return DropdownButtonFormField<String>(
                    value: _selectedCategoryId,
                    items: items, 
                    onChanged: (v) => setState(() => _selectedCategoryId = v),
                    decoration: _inputStyle("Kategori", Icons.category),
                    validator: (v) => v == null ? "Wajib pilih kategori" : null,
                  );
                },
              ),
              const SizedBox(height: 15),
              
              // 3. INPUT TEXT FIELDS
              TextFormField(
                controller: _nameController,
                decoration: _inputStyle("Nama Menu", Icons.coffee),
                validator: (v) => v!.isEmpty ? "Nama wajib diisi" : null,
              ),
              const SizedBox(height: 15),

              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputStyle("Harga (Rp)", Icons.attach_money),
                validator: (v) => v!.isEmpty ? "Harga wajib diisi" : null,
              ),
              const SizedBox(height: 15),

              // PERBAIKAN DI SINI: hintText masuk ke dalam parameter fungsi
              TextFormField(
                controller: _flavorController,
                decoration: _inputStyle(
                  "Varian (Pisahkan koma)", 
                  Icons.layers, 
                  hintText: "Contoh: Hot, Ice, Less Sugar" // Sekarang sudah benar
                ),
              ),
              const SizedBox(height: 15),

              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: _inputStyle("Deskripsi", Icons.description),
              ),
              
              const SizedBox(height: 30),

              // 4. TOMBOL UPDATE
              SizedBox(
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D47A1),
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                  ),
                  onPressed: _isLoading ? null : _updateProduct,
                  child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text("SIMPAN PERUBAHAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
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