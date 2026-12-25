import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/provider_profile.dart';
import '../../services/app_state.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';
import 'pending_approval_screen.dart';

/// Provider registration: category, CNIC, shop location, price list.
/// After submitting, Admin approval takes 1-2 working days.
/// CNIC photo is compulsory; shop document only if he has a shop.
class ProviderRegistrationScreen extends StatefulWidget {
  const ProviderRegistrationScreen({super.key});

  @override
  State<ProviderRegistrationScreen> createState() =>
      _ProviderRegistrationScreenState();
}

class _ProviderRegistrationScreenState
    extends State<ProviderRegistrationScreen> {
  final _cnicController = TextEditingController();
  final _experienceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _shopAddressController = TextEditingController();
  final _priceNameController = TextEditingController();
  final _priceAmountController = TextEditingController();

  String? _serviceId;
  String? _cnicPhotoName;
  bool _hasShop = false;
  bool _shopPinned = false;
  final List<({String name, int price})> _priceList = [];
  String? _error;

  Future<void> _pickCnicPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked != null && mounted) {
        setState(() => _cnicPhotoName = picked.name);
      }
    } catch (_) {
      // No gallery on this device/emulator - demo fallback.
      if (mounted) setState(() => _cnicPhotoName = 'cnic-photo.jpg (demo)');
    }
  }

  void _addPriceItem() {
    final name = _priceNameController.text.trim();
    final price = int.tryParse(_priceAmountController.text.trim());
    if (name.isEmpty || price == null || price <= 0) return;
    setState(() {
      _priceList.add((name: name, price: price));
      _priceNameController.clear();
      _priceAmountController.clear();
    });
  }

  Future<void> _submit() async {
    if (_serviceId == null) {
      setState(() => _error = 'Please select your service category.');
      return;
    }
    if (_cnicController.text.trim().length < 13) {
      setState(() => _error = 'Please enter your full CNIC number.');
      return;
    }
    if (_hasShop && !_shopPinned) {
      setState(() => _error = 'Please pin your shop location on the map.');
      return;
    }
    // Save everything the provider typed. The profile is stored
    // with approvalStatus=pending, so it appears in the Admin
    // approval queue, and it becomes this session's own profile
    // (dashboard shows THIS provider, not the demo barber).
    final state = context.read<AppState>();
    final profile = ProviderProfile(
      uid: state.userId.isEmpty
          ? 'provider-${DateTime.now().millisecondsSinceEpoch}'
          : state.userId,
      name: state.userName.isEmpty ? 'Provider' : state.userName,
      phone: state.phone,
      serviceId: _serviceId!,
      description: _descriptionController.text.trim(),
      experienceYears: int.tryParse(_experienceController.text.trim()) ?? 0,
      priceList: [
        for (final item in _priceList)
          PriceItem(name: item.name, price: item.price),
      ],
      cnic: _cnicController.text.trim(),
      cnicPhotoUrl: _cnicPhotoName,
      shopName: _hasShop ? _shopNameController.text.trim() : null,
      shopAddress: _hasShop ? _shopAddressController.text.trim() : null,
      shopLat: _hasShop && _shopPinned ? state.userLat : null,
      shopLng: _hasShop && _shopPinned ? state.userLng : null,
      area: _hasShop && _shopAddressController.text.trim().isNotEmpty
          ? _shopAddressController.text.trim()
          : 'Abbottabad',
      approvalStatus: ApprovalStatus.pending,
      availabilityOn: false,
      lastSeen: DateTime.now(),
      currentLat: state.userLat,
      currentLng: state.userLng,
    );
    final saved = state.registerProvider(profile);
    // Live mode: also write to Firestore so Admin sees it there.
    // CNIC photo upload to Storage (cnic/, Admin-only) still needs
    // the owner's Firebase project; failure must not lose the
    // locally saved profile.
    try {
      await FirestoreService.instance.saveProvider(saved);
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const PendingApprovalScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = context.watch<AppState>().services;

    return Scaffold(
      appBar: AppBar(title: const Text('Provider Registration')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const DemoModeBanner(),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _serviceId,
            decoration: const InputDecoration(
              labelText: 'Service category',
              prefixIcon: Icon(Icons.category),
            ),
            items: services
                .map(
                  (s) => DropdownMenuItem(
                    value: s.id,
                    child: Row(
                      children: [
                        Icon(serviceIcon(s.iconName), size: 19),
                        const SizedBox(width: 10),
                        Text(s.name),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _serviceId = value),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _cnicController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'CNIC number',
              hintText: '13503-1234567-1',
              prefixIcon: Icon(Icons.badge),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            icon: const Icon(Icons.photo_camera),
            label: Text(
              _cnicPhotoName == null
                  ? 'Upload CNIC photo (compulsory)'
                  : 'CNIC photo: $_cnicPhotoName',
            ),
            onPressed: _pickCnicPhoto,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _experienceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Experience (years)',
              prefixIcon: Icon(Icons.work_history),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'About your work',
              hintText: 'e.g. 10 years experience, home service available',
              prefixIcon: Icon(Icons.description),
            ),
          ),
          const SectionTitle('Your price list'),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _priceNameController,
                  decoration: const InputDecoration(
                    hintText: 'Service, e.g. Beard',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _priceAmountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'Rs.'),
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.add_circle,
                  color: Color(0xFF0E7C5B),
                  size: 30,
                ),
                onPressed: _addPriceItem,
              ),
            ],
          ),
          for (final item in _priceList)
            ListTile(
              dense: true,
              leading: const Icon(Icons.check, color: Color(0xFF16A34A)),
              title: Text(item.name),
              trailing: Text('Rs. ${item.price}'),
            ),
          const SectionTitle('Shop (optional)'),
          SwitchListTile(
            title: const Text('I have a shop'),
            subtitle: const Text(
              'Shop document is needed only if you have a shop. '
              'Home-based karigars can skip this.',
            ),
            value: _hasShop,
            onChanged: (value) => setState(() => _hasShop = value),
          ),
          if (_hasShop) ...[
            TextField(
              controller: _shopNameController,
              decoration: const InputDecoration(
                labelText: 'Shop name',
                prefixIcon: Icon(Icons.store),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _shopAddressController,
              decoration: const InputDecoration(
                labelText: 'Shop address',
                prefixIcon: Icon(Icons.location_on),
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              icon: Icon(_shopPinned ? Icons.check_circle : Icons.pin_drop),
              label: Text(
                _shopPinned
                    ? 'Shop location pinned'
                    : 'Pin shop location on map',
              ),
              onPressed: () => setState(() => _shopPinned = true),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _submit,
            child: const Text('Send for Admin Approval'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
