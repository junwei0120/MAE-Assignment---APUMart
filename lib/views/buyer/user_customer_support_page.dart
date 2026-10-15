import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class UCustomerSupportPage extends StatefulWidget {
  const UCustomerSupportPage({super.key});

  @override
  State<UCustomerSupportPage> createState() => _UCustomerSupportPageState();
}

class _UCustomerSupportPageState extends State<UCustomerSupportPage> {
  final _formKey = GlobalKey<FormState>();
  final _complaintController = TextEditingController();
  String _category = 'Order issue';
  bool _isSubmitting = false;

  static const _categories = [
    'Order issue',
    'Payment issue',
    'Product issue',
    'Seller issue',
    'App issue',
    'Other',
  ];

  @override
  void dispose() {
    _complaintController.dispose();
    super.dispose();
  }

  Future<void> _submitComplaint() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to submit a complaint.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await FirebaseFirestore.instance.collection('complaints').add({
        'userId': user.uid,
        'userName': user.displayName ?? '',
        'email': user.email ?? '',
        'category': _category,
        'message': _complaintController.text.trim(),
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _complaintController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your complaint was sent to the APUMart admin team.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send your complaint: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (FirebaseAuth.instance.currentUser == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFFFFCF5),
        body: Center(child: Text('Sign in to contact customer support.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFFCF5),
      appBar: AppBar(title: const Text('Customer Support')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(
                Icons.support_agent,
                size: 56,
                color: Color(0xFFE9573F),
              ),
              const SizedBox(height: 12),
              Text(
                'How can we help?',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Tell us about the issue and the APUMart admin team will review your complaint.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Issue type',
                  border: OutlineInputBorder(),
                ),
                items: _categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _complaintController,
                minLines: 5,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Describe the issue',
                  hintText: 'Please explain what happened...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please describe your issue.';
                  }
                  if (value.trim().length < 10) {
                    return 'Please provide at least 10 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _submitComplaint,
                icon: _isSubmitting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(_isSubmitting ? 'Sending...' : 'Send complaint'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: const Color(0xFF073566),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
