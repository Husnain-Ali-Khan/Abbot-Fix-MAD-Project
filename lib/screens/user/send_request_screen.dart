import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils.dart';
import '../../services/app_state.dart';
import 'waiting_screen.dart';

/// Confirm before sending: address, problem, distance, visiting charges.
/// Exact address/location is shared with the provider only after he
/// accepts (locked flow privacy rule).
class SendRequestScreen extends StatefulWidget {
  const SendRequestScreen({super.key, required this.providerUid});

  final String providerUid;

  @override
  State<SendRequestScreen> createState() => _SendRequestScreenState();
}

class _SendRequestScreenState extends State<SendRequestScreen> {
  final _addressController = TextEditingController();
  final _problemController = TextEditingController();
  String? _error;

  void _send() {
    final address = _addressController.text.trim();
    if (address.isEmpty) {
      setState(() => _error = 'Please write your address / area.');
      return;
    }
    final state = context.read<AppState>();
    final provider = state.providers.firstWhere(
      (p) => p.uid == widget.providerUid,
    );
    final booking = state.createRequest(
      provider: provider,
      address: address,
      problem: _problemController.text.trim(),
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => WaitingScreen(bookingId: booking.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final provider = state.providers.firstWhere(
      (p) => p.uid == widget.providerUid,
    );
    final distance = state.distanceTo(provider);
    final charges = visitingCharges(distance);
    final eta = estimatedArrivalMinutes(distance);

    return Scaffold(
      appBar: AppBar(title: const Text('Send Request')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.handyman)),
              title: Text(provider.name),
              subtitle: Text(
                '${provider.area} - ${formatDistance(distance)} away - '
                'approx. $eta min',
              ),
              trailing: Text(
                'Visit\n${formatRupees(charges)}',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0E7C5B),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _addressController,
            decoration: const InputDecoration(
              labelText: 'Your address / area',
              hintText: 'House, street, area - Abbottabad',
              prefixIcon: Icon(Icons.home),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _problemController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'What work do you need? (optional)',
              hintText: 'e.g. Beard + haircut at home',
              prefixIcon: Icon(Icons.description),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            icon: const Icon(Icons.photo_camera),
            label: const Text('Add problem photo (optional)'),
            onPressed: () {
              // Real flow: image_picker -> Firebase Storage -> URL in
              // booking.problemPhotoUrl. Demo just confirms the tap.
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Photo upload connects with Firebase Storage.'),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Your exact address and phone number are shared only after '
              'the provider accepts. He gets 3 minutes to accept or '
              'reject. Visiting charges are one-time; work price is '
              'agreed face to face.',
              style: TextStyle(fontSize: 13),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.send),
            label: const Text('Send Request'),
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}
