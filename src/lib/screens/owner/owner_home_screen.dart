import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/floating_notification_button.dart';
import 'stock_product_management_screen.dart';
import '../customer/feedback_screen.dart';
import 'ai_analytics_screen.dart';
import 'authentication.dart';
import 'order_processing_screen.dart';
import 'payment_verification_screen.dart';
import 'customer_list_screen.dart';

class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  bool _hasShownInsightPopup = false;

  @override
  void initState() {
    super.initState();
    // Automatically show a small AI Sales Insight popup on login
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasShownInsightPopup) return;
      _hasShownInsightPopup = true;
      _showSalesInsightPopup();
    });
  }

  void _showSalesInsightPopup() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEA),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFF4C430)),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Color(0xFF222222),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Sales Insight Summary',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF222222),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This Month Snapshot:',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF555555),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEA),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFF4C430)),
              ),
              child: const Column(
                children: [
                  _InsightRow(
                    label: 'Verified Sales',
                    value: 'RM1,120.00 (+18%)',
                  ),
                  SizedBox(height: 6),
                  _InsightRow(label: 'Verified Orders', value: '58 orders'),
                  SizedBox(height: 6),
                  _InsightRow(
                    label: 'Low / Out of Stock',
                    value: '2 items',
                    valueColor: Color(0xFFC62828),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Restock Popia Simpul (0 left) and Seaweed Spicy Cheese (5 left) before the weekend peak.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: Color(0xFF333333),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(
              'Later',
              style: TextStyle(
                color: Color(0xFF666666),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF222222),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AiAnalyticsScreen()),
              );
            },
            child: const Text(
              'View Sales Insights',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    await context.read<AuthProvider>().signOut();
    if (!context.mounted) return;
    context.read<PaymentProvider>().setOwnerLogin(false);
    Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Logout',
          icon: const Icon(Icons.logout, color: Color(0xFF222222)),
          onPressed: () => _handleLogout(context),
        ),
        title: Image.asset(
          'assets/images/kerepekhub_logo_font.png',
          height: 26,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Text(
            'KerepekHub',
            style: TextStyle(
              color: Color(0xFF222222),
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Sales Insights',
            icon: const Icon(Icons.auto_awesome, color: Color(0xFF222222)),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AiAnalyticsScreen()),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFEEEEEE), height: 1),
        ),
      ),
      floatingActionButton: const FloatingNotificationButton(isOwner: true),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  children: [
                    Expanded(
                      child: _OwnerBannerTile(
                        label: 'ORDERS',
                        imageAsset: 'assets/images/seaweed_original.png',
                        overlayColor: const Color(0x990F766E),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const OrderProcessingScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: _OwnerBannerTile(
                        label: 'MENU',
                        imageAsset: 'assets/images/spicy_cheese.png',
                        overlayColor: const Color(0x99D97706),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const StockProductManagementScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: _OwnerBannerTile(
                        label: 'REVIEWS',
                        imageAsset: 'assets/images/nestum_milk.png',
                        overlayColor: const Color(0x993730A3),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FeedbackScreen(isOwner: true),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: _OwnerBannerTile(
                        label: 'PAYMENTS',
                        imageAsset: 'assets/images/seaweed_spicy.png',
                        overlayColor: const Color(0x991F2937),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PaymentVerificationScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: _OwnerBannerTile(
                        label: 'CUSTOMERS',
                        imageAsset: 'assets/images/nestum_milk.png',
                        overlayColor: const Color.fromARGB(153, 163, 48, 67),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CustomerListScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),      
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                '- Crisp delicacy brought to you by Serooja -',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF222222),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerBannerTile extends StatelessWidget {
  final String label;
  final String imageAsset;
  final Color overlayColor;
  final VoidCallback onTap;

  const _OwnerBannerTile({
    required this.label,
    required this.imageAsset,
    required this.overlayColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: overlayColor,
      borderRadius: BorderRadius.circular(4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            Container(color: overlayColor),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: Colors.white,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _InsightRow({
    required this.label,
    required this.value,
    this.valueColor = const Color(0xFF222222),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12.5, color: Color(0xFF555555)),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
