import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/business.dart';

typedef BusinessImageUpload = ({
  Uint8List bytes,
  String contentType,
});

class AdminDashboardScreen extends StatefulWidget {
  final List<Business> businesses;
  final Future<void> Function()? onLogout;
  final Future<void> Function(Business) onAddBusiness;
  final Future<void> Function(Business) onUpdateBusiness;
  final Future<void> Function(String businessId, String name) onRenameBusiness;
  final Future<void> Function(String) onDeleteBusiness;
  final Future<String> Function(
    Uint8List, {
    required String contentType,
  }) onUploadBusinessImage;
  final Future<void> Function(String) onDeleteBusinessImage;

  const AdminDashboardScreen({
    super.key,
    required this.businesses,
    this.onLogout,
    required this.onAddBusiness,
    required this.onUpdateBusiness,
    required this.onRenameBusiness,
    required this.onDeleteBusiness,
    required this.onUploadBusinessImage,
    required this.onDeleteBusinessImage,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController(text: 'Shops');
  final _locationController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _itemsController = TextEditingController();
  final _imagePicker = ImagePicker();
  List<BusinessImageUpload> _selectedImages = [];
  bool _isSavingBusiness = false;

  Future<List<String>> _uploadBusinessImages(
    List<BusinessImageUpload> images,
  ) async {
    final urls = <String>[];
    for (var index = 0; index < images.length; index++) {
      final image = images[index];
      try {
        urls.add(
          await widget.onUploadBusinessImage(
            image.bytes,
            contentType: image.contentType,
          ),
        );
      } catch (error) {
        throw StateError(
            'Photo ${index + 1} of ${images.length} failed: $error');
      }
    }
    return urls;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _locationController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _descriptionController.dispose();
    _itemsController.dispose();
    super.dispose();
  }

  Future<List<BusinessImageUpload>?> _pickBusinessImages() async {
    try {
      final files = await _imagePicker.pickMultiImage(
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (files.isEmpty) return null;
      if (files.length > 8) {
        throw const FormatException('Choose no more than 8 photos at a time.');
      }

      final images = <BusinessImageUpload>[];
      for (final file in files) {
        final mimeType = file.mimeType?.toLowerCase();
        final extension = file.name.split('.').last.toLowerCase();
        final contentType = switch (mimeType) {
          'image/jpeg' => 'image/jpeg',
          'image/png' => 'image/png',
          'image/webp' => 'image/webp',
          _ when extension == 'jpg' || extension == 'jpeg' => 'image/jpeg',
          _ when extension == 'png' => 'image/png',
          _ when extension == 'webp' => 'image/webp',
          _ => null,
        };
        if (contentType == null) {
          throw const FormatException('Choose JPEG, PNG, or WebP photos.');
        }
        final bytes = await file.readAsBytes();
        if (bytes.lengthInBytes > 10 * 1024 * 1024) {
          throw const FormatException('Each photo must be smaller than 10 MB.');
        }
        images.add((bytes: bytes, contentType: contentType));
      }
      return images;
    } catch (error) {
      if (!mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select photo: $error')),
      );
      return null;
    }
  }

  Future<void> _submitBusiness() async {
    if (_isSavingBusiness || !_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);

    final items = _itemsController.text
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    final latitude = double.tryParse(_latitudeController.text.trim());
    final longitude = double.tryParse(_longitudeController.text.trim());

    setState(() => _isSavingBusiness = true);
    try {
      final uploadedImageUrls = await _uploadBusinessImages(_selectedImages);
      final business = Business(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text.trim(),
        category: _categoryController.text.trim(),
        location: _locationController.text.trim(),
        address: _addressController.text.trim(),
        phone: _phoneController.text.trim(),
        description: _descriptionController.text.trim(),
        items: items.isEmpty ? ['General service'] : items,
        imageUrl: uploadedImageUrls.firstOrNull ?? '',
        imageUrls: uploadedImageUrls,
        rating: 0,
        ratingCount: 0,
        latitude: latitude,
        longitude: longitude,
      );
      await widget.onAddBusiness(business);
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save business: $error')),
      );
      return;
    } finally {
      if (mounted) setState(() => _isSavingBusiness = false);
    }

    setState(() => _selectedImages = []);
    _formKey.currentState!.reset();
    _categoryController.text = 'Shops';
    _nameController.clear();
    _locationController.clear();
    _addressController.clear();
    _phoneController.clear();
    _latitudeController.clear();
    _longitudeController.clear();
    _descriptionController.clear();
    _itemsController.clear();

    messenger.showSnackBar(
      const SnackBar(content: Text('Business added successfully.')),
    );
  }

  Future<void> _selectBusinessImages() async {
    final images = await _pickBusinessImages();
    if (mounted && images != null) {
      if (_selectedImages.length + images.length > 8) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A business can have up to 8 photos.')),
        );
        return;
      }
      setState(() => _selectedImages = [..._selectedImages, ...images]);
    }
  }

  Future<void> _editBusinessPhoto(Business business) async {
    final images = await _pickBusinessImages();
    if (!mounted || images == null) return;
    if (business.imageUrls.length + images.length > 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A business can have up to 8 photos.')),
      );
      return;
    }

    if (_isSavingBusiness) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSavingBusiness = true);
    try {
      final uploadedImageUrls = await _uploadBusinessImages(images);
      final allImageUrls = [...business.imageUrls, ...uploadedImageUrls];
      await widget.onUpdateBusiness(
        Business(
          id: business.id,
          name: business.name,
          category: business.category,
          location: business.location,
          address: business.address,
          phone: business.phone,
          description: business.description,
          items: business.items,
          imageUrl: allImageUrls.firstOrNull ?? '',
          imageUrls: allImageUrls,
          rating: business.rating,
          ratingCount: business.ratingCount,
          latitude: business.latitude,
          longitude: business.longitude,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not update business photos: $error')),
      );
      return;
    } finally {
      if (mounted) setState(() => _isSavingBusiness = false);
    }

    messenger.showSnackBar(
      SnackBar(content: Text('Photos updated for ${business.name}.')),
    );
  }

  Future<void> _removeBusinessPhoto(Business business) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.onUpdateBusiness(
        Business(
          id: business.id,
          name: business.name,
          category: business.category,
          location: business.location,
          address: business.address,
          phone: business.phone,
          description: business.description,
          items: business.items,
          imageUrl: '',
          imageUrls: const [],
          rating: business.rating,
          ratingCount: business.ratingCount,
          latitude: business.latitude,
          longitude: business.longitude,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not remove business photo: $error')),
      );
      return;
    }

    try {
      for (final imageUrl in business.imageUrls) {
        await widget.onDeleteBusinessImage(imageUrl);
      }
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Photo removed from the listing, but its stored file could not be deleted: $error',
          ),
        ),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Photos removed from ${business.name}. Cloudinary files remain online until deleted from Cloudinary.',
        ),
      ),
    );
  }

  Future<void> _editBusinessName(Business business) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController(text: business.name);
    final formKey = GlobalKey<FormState>();
    final updatedName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit shop name'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Shop name',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter a shop name'
                : null,
            onFieldSubmitted: (_) {
              if (formKey.currentState!.validate()) {
                Navigator.of(context).pop(controller.text.trim());
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(context).pop(controller.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();
    final trimmedName = updatedName?.trim();
    if (!mounted ||
        trimmedName == null ||
        trimmedName.isEmpty ||
        trimmedName == business.name) {
      return;
    }

    try {
      await widget.onRenameBusiness(business.id, trimmedName);
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not update shop name: $error')),
      );
      return;
    }
    messenger.showSnackBar(
      const SnackBar(content: Text('Shop name updated successfully.')),
    );
  }

  Future<void> _editBusinessMapLocation(Business business) async {
    final messenger = ScaffoldMessenger.of(context);
    final latitudeController = TextEditingController(
      text: business.latitude?.toString() ?? '',
    );
    final longitudeController = TextEditingController(
      text: business.longitude?.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();
    final location = await showDialog<({double? latitude, double? longitude})>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Map location for ${business.name}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: latitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Latitude',
                  hintText: 'e.g. 10.9520',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) {
                    return longitudeController.text.trim().isNotEmpty
                        ? 'Enter both coordinates'
                        : null;
                  }
                  final coordinate = double.tryParse(text);
                  if (coordinate == null ||
                      coordinate < -90 ||
                      coordinate > 90) {
                    return 'Enter a latitude from -90 to 90';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: longitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Longitude',
                  hintText: 'e.g. 78.4250',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) {
                    return latitudeController.text.trim().isNotEmpty
                        ? 'Enter both coordinates'
                        : null;
                  }
                  final coordinate = double.tryParse(text);
                  if (coordinate == null ||
                      coordinate < -180 ||
                      coordinate > 180) {
                    return 'Enter a longitude from -180 to 180';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'Leave both blank to open Maps using the saved address instead.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(dialogContext).pop((
                latitude: double.tryParse(latitudeController.text.trim()),
                longitude: double.tryParse(longitudeController.text.trim()),
              ));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    latitudeController.dispose();
    longitudeController.dispose();

    if (!mounted || location == null) return;
    if (location.latitude == business.latitude &&
        location.longitude == business.longitude) {
      return;
    }

    try {
      await widget.onUpdateBusiness(
        Business(
          id: business.id,
          name: business.name,
          category: business.category,
          location: business.location,
          address: business.address,
          phone: business.phone,
          description: business.description,
          items: business.items,
          imageUrl: business.imageUrl,
          imageUrls: business.imageUrls,
          rating: business.rating,
          ratingCount: business.ratingCount,
          latitude: location.latitude,
          longitude: location.longitude,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not update map location: $error')),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text('Map location updated for ${business.name}.')),
    );
  }

  Future<void> _deleteBusiness(Business business) async {
    final messenger = ScaffoldMessenger.of(context);
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete business?'),
        content: Text('Remove "${business.name}" from the directory?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || shouldDelete != true) return;
    try {
      await widget.onDeleteBusiness(business.id);
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not delete business: $error')),
      );
      return;
    }
    messenger.showSnackBar(
      const SnackBar(content: Text('Business deleted successfully.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await widget.onLogout?.call();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add New Business',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                          labelText: 'Business name',
                          border: OutlineInputBorder()),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Required'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: 'Shops',
                      items: const [
                        DropdownMenuItem(value: 'Shops', child: Text('Shops')),
                        DropdownMenuItem(value: 'Gyms', child: Text('Gyms')),
                        DropdownMenuItem(
                            value: 'Stores', child: Text('Stores')),
                        DropdownMenuItem(
                            value: 'Workshops', child: Text('Workshops')),
                        DropdownMenuItem(
                            value: 'Hotels', child: Text('Hotels')),
                        DropdownMenuItem(
                            value: 'Restaurants', child: Text('Restaurants')),
                        DropdownMenuItem(
                            value: 'Services', child: Text('Services')),
                      ],
                      onChanged: (value) =>
                          _categoryController.text = value ?? 'Shops',
                      decoration: const InputDecoration(
                          labelText: 'Category', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                          labelText: 'Location', border: OutlineInputBorder()),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Required'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressController,
                      decoration: const InputDecoration(
                          labelText: 'Address', border: OutlineInputBorder()),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Required'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _latitudeController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Latitude (optional, for exact map pin)',
                        hintText: 'e.g. 10.9520',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return _longitudeController.text.trim().isNotEmpty
                              ? 'Enter both latitude and longitude'
                              : null;
                        }
                        final coordinate = double.tryParse(text);
                        if (coordinate == null ||
                            coordinate < -90 ||
                            coordinate > 90) {
                          return 'Enter a latitude from -90 to 90';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _longitudeController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Longitude (optional, for exact map pin)',
                        hintText: 'e.g. 78.4250',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return _latitudeController.text.trim().isNotEmpty
                              ? 'Enter both latitude and longitude'
                              : null;
                        }
                        final coordinate = double.tryParse(text);
                        if (coordinate == null ||
                            coordinate < -180 ||
                            coordinate > 180) {
                          return 'Enter a longitude from -180 to 180';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                          labelText: 'Phone', border: OutlineInputBorder()),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Required'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder()),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Required'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _itemsController,
                      decoration: const InputDecoration(
                          labelText: 'Available items (comma separated)',
                          border: OutlineInputBorder()),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Required'
                              : null,
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Business photos',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          if (_selectedImages.isNotEmpty)
                            SizedBox(
                              height: 116,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _selectedImages.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) => Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.memory(
                                        _selectedImages[index].bytes,
                                        height: 116,
                                        width: 144,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      right: 4,
                                      top: 4,
                                      child: IconButton.filledTonal(
                                        tooltip: 'Remove selected photo',
                                        onPressed: () => setState(
                                          () => _selectedImages.removeAt(index),
                                        ),
                                        icon: const Icon(Icons.close, size: 18),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _selectBusinessImages,
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(
                              _selectedImages.isEmpty
                                  ? 'Choose photos'
                                  : 'Add more photos',
                            ),
                          ),
                          const Text(
                            'Optional. Add up to 8 JPEG, PNG, or WebP photos.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSavingBusiness ? null : _submitBusiness,
                        child: Text(
                          _isSavingBusiness
                              ? 'Uploading and saving…'
                              : 'Save Business',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Current Businesses',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...widget.businesses.map(
                (business) => Card(
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: business.imageUrl.isEmpty
                          ? Container(
                              width: 52,
                              height: 52,
                              color: Colors.blue.shade50,
                              child: const Icon(Icons.store_outlined),
                            )
                          : Image.network(
                              business.imageUrl,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 52,
                                height: 52,
                                color: Colors.blue.shade50,
                                child: const Icon(Icons.broken_image_outlined),
                              ),
                            ),
                    ),
                    title: Text(business.name),
                    subtitle:
                        Text('${business.category} • ${business.location}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          business.ratingCount == 0
                              ? 'New'
                              : '${business.rating.toStringAsFixed(1)} ★',
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Manage business',
                          onSelected: (action) {
                            switch (action) {
                              case 'name':
                                _editBusinessName(business);
                              case 'photo':
                                _editBusinessPhoto(business);
                              case 'location':
                                _editBusinessMapLocation(business);
                              case 'remove_photo':
                                _removeBusinessPhoto(business);
                              case 'delete':
                                _deleteBusiness(business);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'name',
                              child: ListTile(
                                leading: Icon(Icons.edit_outlined),
                                title: Text('Edit name'),
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'photo',
                              child: ListTile(
                                leading: Icon(Icons.photo_camera_back_outlined),
                                title: Text('Add photos'),
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'location',
                              child: ListTile(
                                leading: Icon(Icons.location_on_outlined),
                                title: Text('Edit map coordinates'),
                              ),
                            ),
                            if (business.imageUrls.isNotEmpty ||
                                business.imageUrl.isNotEmpty)
                              const PopupMenuItem(
                                value: 'remove_photo',
                                child: ListTile(
                                  leading: Icon(Icons.hide_image_outlined),
                                  title: Text('Remove all photos'),
                                ),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                leading: Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                title: Text('Delete business'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
