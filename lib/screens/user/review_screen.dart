import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils.dart';
import '../../models/review.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

/// Opens after work is done and payment is made.
/// One review per completed booking.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  double _rating = 5;
  final _commentController = TextEditingController();

  void _submit() {
    final state = context.read<AppState>();
    final booking = state.bookingById(widget.bookingId);
    if (booking == null) return;
    if (state.hasReviewForBooking(booking.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This booking is already reviewed.')),
      );
      return;
    }
    state.addReview(
      Review(
        id: 'review-${DateTime.now().millisecondsSinceEpoch}',
        bookingId: booking.id,
        userId: booking.userId,
        providerId: booking.providerId,
        userName: state.userName.isEmpty ? 'Customer' : state.userName,
        rating: _rating,
        comment: _commentController.text.trim(),
        createdAt: DateTime.now(),
      ),
    );
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Shukriya!'),
        content: const Text('Your review has been submitted.'),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final booking = state.bookingById(widget.bookingId);

    return Scaffold(
      appBar: AppBar(title: const Text('Rate your experience')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.check_circle, size: 64, color: Color(0xFF16A34A)),
            const SizedBox(height: 16),
            Text(
              'Work completed by ${booking?.providerName ?? 'provider'}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            if (booking?.amountPaid != null) ...[
              const SizedBox(height: 6),
              Text(
                'Amount paid: ${formatRupees(booking!.amountPaid!)}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ],
            const SizedBox(height: 28),
            const Text(
              'How was the service?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 10),
            StarRatingInput(
              rating: _rating,
              onChanged: (value) => setState(() => _rating = value),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _commentController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Write a review (optional)',
                hintText: 'Work quality, behaviour, time...',
              ),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _submit,
              child: const Text('Submit Review'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('Skip'),
            ),
          ],
        ),
      ),
    );
  }
}
