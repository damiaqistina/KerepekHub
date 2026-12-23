import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'authentication.dart';
import 'receipt_verification.dart';
import '../../widgets/kerepekhub_app_bar.dart';

const _ink = Color(0xFF222222);

class PaymentVerificationScreen extends StatefulWidget {
  const PaymentVerificationScreen({super.key});

  @override
  State<PaymentVerificationScreen> createState() =>
      _PaymentVerificationScreenState();
}

class _PaymentVerificationScreenState
    extends State<PaymentVerificationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PaymentProvider>().loadPayments();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PaymentProvider>();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KerepekHubAppBar(
        screenName: 'Payment Verification',
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Payment verification',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh payments',
                  onPressed: provider.isLoading ? null : provider.loadPayments,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          Expanded(child: _paymentList(provider)),
        ],
      ),
    );
  }

  Widget _paymentList(PaymentProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: provider.loadPayments,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }
    if (!provider.ownerLogin) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Access denied. Please sign in with an authorised business owner account.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final payments = provider.payments;
    return RefreshIndicator(
      onRefresh: provider.loadPayments,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        itemCount: payments.isEmpty ? 1 : payments.length,
        itemBuilder: (context, index) {
          if (payments.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('No payments found.')),
            );
          }
          final payment = payments[index];
          return _PaymentRow(
            payment: payment,
            onTap: () async {
              await Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => OrderReceiptScreen(payment: payment),
                ),
              );
              if (mounted) await provider.loadPayments();
            },
          );
        },
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final Payment payment;
  final VoidCallback onTap;

  const _PaymentRow({required this.payment, required this.onTap});

  @override
  Widget build(BuildContext context) => Card(
        color: Colors.white,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Color(0xFFCCCCCC)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${payment.displayOrderID} • ${payment.customerName}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'RM ${payment.amount.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(payment.paymentMethod),
                      Text('Order status: ${payment.orderStatus}'),
                      if (payment.rejectReason.isNotEmpty)
                        Text(
                          'Reason: ${payment.rejectReason}',
                          style: const TextStyle(color: Colors.red),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(child: _Status(status: payment.paymentStatus)),
              ],
            ),
          ),
        ),
      );
}

class _Status extends StatelessWidget {
  final String status;
  const _Status({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = status == 'Verified'
        ? const Color(0xFF2E9E5B)
        : status == 'Rejected'
            ? const Color(0xFFE53935)
            : const Color(0xFF886400);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class OrderReceiptScreen extends StatefulWidget {
  final Payment payment;
  const OrderReceiptScreen({super.key, required this.payment});

  @override
  State<OrderReceiptScreen> createState() => _OrderReceiptScreenState();
}

class _OrderReceiptScreenState extends State<OrderReceiptScreen> {
  bool _busy = false;
  bool _openingPdf = false;
  Future<String>? _imageUrl;
  Payment get payment => widget.payment;

  @override
  void initState() {
    super.initState();
    if (!payment.isCash &&
        payment.receiptType == 'image' &&
        payment.receiptURL.isNotEmpty) {
      _imageUrl = context.read<PaymentProvider>().getReceiptUrl(payment);
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openPdf() async {
    if (_openingPdf) return;
    setState(() => _openingPdf = true);
    try {
      final url = await context.read<PaymentProvider>().getReceiptUrl(payment);
      if (!mounted) return;
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) _message('Unable to open PDF receipt.');
    } catch (error) {
      _message('Unable to open PDF receipt: $error');
    } finally {
      if (mounted) setState(() => _openingPdf = false);
    }
  }

  Future<void> _verify() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm payment received'),
        content: Text(
          'Confirm that you have actually received '
          'RM ${payment.amount.toStringAsFixed(2)} '
          '${payment.isCash ? 'in cash' : 'from the customer'} '
          'before verifying this payment.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _saveDecision();
  }

  Future<void> _reject() async {
    if (_busy) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectReasonDialog(),
    );
    if (!mounted || reason == null) return;
    await _saveDecision(reason: reason);
  }

  Future<void> _saveDecision({String? reason}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final provider = context.read<PaymentProvider>();
      if (reason == null) {
        await provider.verifyPayment(payment.orderID);
      } else {
        await provider.rejectPayment(payment.orderID, reason);
      }
      if (!mounted) return;
      _message(reason == null ? 'Payment verified.' : 'Payment rejected.');
      Navigator.pop(context);
    } catch (error) {
      _message('Unable to update payment: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _receiptViewer() {
    if (payment.isCash) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          border: Border.all(color: Colors.amber.shade200),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'Cash payment. Verify only after receiving the full amount during collection.',
        ),
      );
    }

    if (payment.isReceiptCorrupted || payment.receiptURL.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'No readable receipt is available.',
          style: TextStyle(color: Colors.red),
        ),
      );
    }

    if (payment.receiptType == 'pdf') {
      return Card(
        elevation: 0,
        color: const Color(0xFFF2F2F2),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.picture_as_pdf, size: 48, color: Colors.red),
              const SizedBox(height: 8),
              const Text('PDF payment receipt'),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _openingPdf ? null : _openPdf,
                  icon: const Icon(Icons.open_in_new),
                  label: Text(_openingPdf ? 'Opening...' : 'Open PDF'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return FutureBuilder<String>(
      future: _imageUrl,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Column(
            children: [
              const Text(
                'Unable to load receipt.',
                style: TextStyle(color: Colors.red),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _imageUrl =
                        context.read<PaymentProvider>().getReceiptUrl(payment);
                  });
                },
                child: const Text('Try again'),
              ),
            ],
          );
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            snapshot.data!,
            width: double.infinity,
            height: 360,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Receipt could not be displayed.',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final canVerify = payment.isPending &&
        (payment.isCash ||
            (!payment.isReceiptCorrupted && payment.receiptURL.isNotEmpty));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KerepekHubAppBar(
        screenName: 'Payment Verification',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Verify payment · ${payment.displayOrderID}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F2F2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customer: ${payment.customerName}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Expected total: RM ${payment.amount.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text('Delivery method: ${payment.deliveryMethod}'),
                  Text('Payment method: ${payment.paymentMethod}'),
                  Text('Order status: ${payment.orderStatus}'),
                  const SizedBox(height: 8),
                  _Status(status: payment.paymentStatus),
                  if (payment.rejectReason.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Reason: ${payment.rejectReason}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              payment.isCash ? 'Cash payment' : 'Uploaded payment receipt',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            _receiptViewer(),
          ],
        ),
      ),
      bottomNavigationBar: payment.isPending
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Row(
                  children: [
                    if (!payment.isCash) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _busy ? null : _reject,
                          child: const Text('Reject'),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _ink,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: _busy || !canVerify ? null : _verify,
                        child: Text(
                          _busy
                              ? 'Updating...'
                              : payment.isCash
                                  ? 'Confirm cash received'
                                  : 'Verify',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog();

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final _controller = TextEditingController();
  String _reason = 'Incorrect payment amount';
  String? _error;

  static const _reasons = [
    'Incorrect payment amount',
    'Receipt file is unclear',
    'Incorrect recipient details',
    'Other',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Reject payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _reason,
              isExpanded: true,
              items: _reasons
                  .map(
                    (reason) =>
                        DropdownMenuItem(value: reason, child: Text(reason)),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _reason = value ?? '';
                  _error = null;
                });
              },
            ),
            if (_reason == 'Other') ...[
              const SizedBox(height: 10),
              TextField(
                controller: _controller,
                decoration: InputDecoration(
                  labelText: 'Reason',
                  errorText: _error,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final reason =
                  _reason == 'Other' ? _controller.text.trim() : _reason;
              if (reason.isEmpty) {
                setState(() => _error = 'Please enter a reason.');
                return;
              }
              Navigator.pop(context, reason);
            },
            child: const Text('Confirm reject'),
          ),
        ],
      );
}