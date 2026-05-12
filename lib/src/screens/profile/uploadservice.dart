import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:uuid/uuid.dart';

class UploadServicePage extends StatefulWidget {
  final String? serviceId;
  final Map<String, dynamic>? existingService;

  const UploadServicePage({
    super.key,
    this.serviceId,
    this.existingService,
  });

  @override
  _UploadServicePageState createState() => _UploadServicePageState();
}

class _UploadServicePageState extends State<UploadServicePage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();

  static const List<String> _categoryOptions = [
    'Service',
    'Food',
    'Tutoring',
    'Goods',
    'Other',
  ];
  static const List<String> _priceTypeOptions = [
    'Fixed Price',
    'Per Hour',
    'Negotiable',
  ];

  String _selectedCategory = _categoryOptions.first;
  String _selectedPriceType = _priceTypeOptions.first;

  File? _serviceImage;
  String? _existingImageUrl;
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  bool _isLoading = false;
  bool _isEditMode = false;
  String? _serviceId;

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.serviceId != null;
    _serviceId = widget.serviceId;

    if (_isEditMode && widget.existingService != null) {
      final service = widget.existingService!;
      _titleController.text = service['title'] ?? '';
      _descriptionController.text = service['description'] ?? '';
      _priceController.text = (service['price'] ?? 0).toString();
      _tagsController.text =
          (service['tags'] as List<dynamic>?)?.join(', ') ?? '';
      _selectedCategory = service['category'] ?? _categoryOptions.first;
      _selectedPriceType = service['priceType'] ?? _priceTypeOptions.first;
      _existingImageUrl = service['imageUrl'];
    }
  }

  Future<void> _pickImage() async {
    final pickedFile =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _serviceImage = File(pickedFile.path);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No image selected.')),
      );
    }
  }

  Future<String?> _uploadImageToCloudinary(File image) async {
    try {
      final url =
          Uri.parse("https://api.cloudinary.com/v1_1/dkwr04jen/image/upload");
      final request = http.MultipartRequest('POST', url);

      request.fields['upload_preset'] =
          'upload_preset'; // Set in Cloudinary dashboard
      request.files.add(await http.MultipartFile.fromPath('file', image.path));

      final response = await request.send();
      if (response.statusCode == 200) {
        final responseData = await http.Response.fromStream(response);
        final jsonResponse = json.decode(responseData.body);
        return jsonResponse['secure_url'];
      } else {
        print('Cloudinary upload failed: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error uploading to Cloudinary: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  bool _validateForm() {
    if (_titleController.text.trim().isEmpty ||
        _descriptionController.text.trim().isEmpty ||
        _priceController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill in all required fields.')),
      );
      return false;
    }

    final parsedPrice = double.tryParse(_priceController.text.trim());
    if (parsedPrice == null || parsedPrice < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter a valid price.')),
      );
      return false;
    }

    if (_selectedPriceType != 'Negotiable' && parsedPrice == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Price must be greater than 0.')),
      );
      return false;
    }

    return true;
  }

  void _createOrUpdateListing() async {
    if (!_validateForm()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    String? cloudinaryImageUrl = _existingImageUrl;
    final rawTags = _tagsController.text.trim();
    final tags = rawTags.isEmpty
        ? <String>[]
        : rawTags
            .split(',')
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toList();

    if (_serviceImage != null) {
      try {
        cloudinaryImageUrl = await _uploadImageToCloudinary(_serviceImage!);
        if (cloudinaryImageUrl == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to upload image.')),
          );
          setState(() {
            _isLoading = false;
          });
          return;
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Image upload error: $e')),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }
    }

    try {
      final serviceData = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'category': _selectedCategory,
        'priceType': _selectedPriceType,
        'price': double.parse(_priceController.text.trim()),
        'tags': tags,
        'imageUrl': cloudinaryImageUrl ?? '',
        'providerId': _auth.currentUser?.uid ?? 'Unknown User',
      };

      if (_isEditMode && _serviceId != null) {
        // Update existing service
        await _firestore
            .collection('services')
            .doc(_serviceId)
            .update(serviceData);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Listing updated successfully!')),
        );
        Navigator.pop(context, true);
      } else {
        // Create new service
        const uuid = Uuid();
        final serviceId = uuid.v4();
        serviceData['id'] = serviceId;
        serviceData['rating'] = 0.0;
        serviceData['createdAt'] = DateTime.now().toIso8601String();

        await _firestore.collection('services').doc(serviceId).set(serviceData);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Listing created successfully!')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save listing: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _clearForm() {
    _titleController.clear();
    _descriptionController.clear();
    _priceController.clear();
    _tagsController.clear();
    setState(() {
      _serviceImage = null;
      _selectedCategory = _categoryOptions.first;
      _selectedPriceType = _priceTypeOptions.first;
    });
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Listing' : 'Create New Listing'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionLabel('Title *'),
                    TextField(
                      controller: _titleController,
                      decoration:
                          _inputDecoration('e.g., Homemade Meal Delivery'),
                    ),
                    const SizedBox(height: 18),
                    _buildSectionLabel('Description *'),
                    TextField(
                      controller: _descriptionController,
                      minLines: 4,
                      maxLines: 6,
                      decoration: _inputDecoration(
                          'Describe your service or product...'),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionLabel('Category *'),
                              DropdownButtonFormField<String>(
                                initialValue: _selectedCategory,
                                decoration: _inputDecoration('Select category'),
                                items: _categoryOptions
                                    .map(
                                      (option) => DropdownMenuItem<String>(
                                        value: option,
                                        child: Text(option),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() {
                                    _selectedCategory = value;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionLabel('Price Type *'),
                              DropdownButtonFormField<String>(
                                initialValue: _selectedPriceType,
                                decoration:
                                    _inputDecoration('Select price type'),
                                items: _priceTypeOptions
                                    .map(
                                      (option) => DropdownMenuItem<String>(
                                        value: option,
                                        child: Text(option),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() {
                                    _selectedPriceType = value;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _buildSectionLabel('Price (RM) *'),
                    TextField(
                      controller: _priceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: _inputDecoration('0.00'),
                    ),
                    const SizedBox(height: 18),
                    _buildSectionLabel('Tags (comma separated)'),
                    TextField(
                      controller: _tagsController,
                      decoration:
                          _inputDecoration('e.g., healthy, asian, delivery'),
                    ),
                    const SizedBox(height: 18),
                    _buildSectionLabel('Image'),
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 150,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10.0),
                          border: Border.all(
                            color: Colors.grey.shade400,
                            style: BorderStyle.solid,
                          ),
                          color: Colors.grey.shade100,
                        ),
                        child: _serviceImage == null
                            ? (_existingImageUrl != null &&
                                    _existingImageUrl!.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(10.0),
                                    child: Image.network(
                                      _existingImageUrl!,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                    ),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.upload_file,
                                        size: 34,
                                        color: Colors.grey.shade600,
                                      ),
                                      const SizedBox(height: 8),
                                      const Text('Click to upload image'),
                                      const SizedBox(height: 4),
                                      Text(
                                        'PNG, JPG up to 10MB',
                                        style: TextStyle(
                                            color: Colors.grey.shade600),
                                      ),
                                    ],
                                  ))
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(10.0),
                                child: Image.file(
                                  _serviceImage!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _createOrUpdateListing,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF558B2F),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          _isEditMode ? 'Update Listing' : 'Create Listing',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ]),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withAlpha((0.5 * 255).toInt()),
              alignment: Alignment.center,
              child: SizedBox(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                  strokeWidth: 6.0,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}


