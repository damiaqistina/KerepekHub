import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'authentication.dart';

enum _AiRequestState { success, insufficientData, apiError }

class AiAnalyticsScreen extends StatefulWidget {
  const AiAnalyticsScreen({super.key});

  @override
  State<AiAnalyticsScreen> createState() => _AiAnalyticsScreenState();
}

class _AiAnalyticsScreenState extends State<AiAnalyticsScreen> {
  static const Color _brandYellow = Color(0xFFF4C430);
  static const Color _brandCharcoal = Color(0xFF222222);
  static const Color _successGreen = Color(0xFF2E7D32);
  static const Color _dangerRed = Color(0xFFC62828);

  bool _isGenerating = false;
  String _selectedPeriod = 'This Month';
  _AiRequestState _aiState = _AiRequestState.success;

// mock data for AI insights
  final Map<String, Map<String, dynamic>?> _metricsByPeriod = {
    'This Week': {
      'revenue': 248.50,
      'orders': 14,
      'avgOrder': 17.75,
      'lowStockCount': 2,
      'summary':
          'Seaweed Spicy Cheese and Crunchy Spicy Cheese drove 64% of weekly '
          'sales. Restock Popia Simpul (0 left) and Seaweed Spicy Cheese (5 left) '
          'before the weekend peak.',
    },
    'This Month': {
      'revenue': 1120.00,
      'orders': 58,
      'avgOrder': 19.31,
      'lowStockCount': 2,
      'summary':
          'Verified revenue is up 18% compared to last month. '
          'Packet sizes account for 82% of units sold. '
          'Prioritise promoting near best-before batches on the Menu page to reduce wastage.',
    },
    'Last Quarter': null,
  };

  static const List<Map<String, dynamic>> _topProducts = [
    {
      'name': 'Crunchy Spicy Cheese',
      'units': 46,
      'revenue': 414.00,
      'stock': 20,
      'nearExpiry': false,
    },
    {
      'name': 'Seaweed Spicy Cheese',
      'units': 38,
      'revenue': 361.00,
      'stock': 5,
      'nearExpiry': true,
    },
    {
      'name': 'Crunchy Nestum Milk',
      'units': 29,
      'revenue': 261.00,
      'stock': 15,
      'nearExpiry': false,
    },
    {
      'name': 'Seaweed Original',
      'units': 18,
      'revenue': 162.00,
      'stock': 18,
      'nearExpiry': false,
    },
    {
      'name': 'Popia Simpul',
      'units': 8,
      'revenue': 80.00,
      'stock': 0,
      'nearExpiry': false,
    },
  ];

  Future<void> _fetchAiInsights({_AiRequestState? simulateState}) async {
    setState(() => _isGenerating = true);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    final hasSalesData = _metricsByPeriod[_selectedPeriod] != null;
    setState(() {
      _isGenerating = false;
      if (simulateState != null) {
        _aiState = simulateState;
      } else {
        _aiState = hasSalesData
            ? _AiRequestState.success
            : _AiRequestState.insufficientData;
      }
    });

    if (_aiState == _AiRequestState.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('AI sales & stock insights updated.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: _brandCharcoal),
        onPressed: () => Navigator.maybePop(context),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          Image.asset(
            'assets/images/kerepekhub_logo_font.png',
            height: 24,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Text(
              'KerepekHub',
              style: TextStyle(
                color: _brandCharcoal,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            'AI Insights',
            style: TextStyle(
              color: _brandCharcoal,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(color: const Color(0xFFEEEEEE), height: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final paymentProvider = Provider.of<PaymentProvider>(context);

    if (!paymentProvider.ownerLogin) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: _buildAppBar(context),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.lock_outline,
                  size: 48,
                  color: Color(0xFF666666),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Access Denied: Business Owner must be logged in',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _brandCharcoal,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _brandCharcoal,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => paymentProvider.setOwnerLogin(true),
                    child: const Text(
                      'Business Owner Login',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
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

    final data = _metricsByPeriod[_selectedPeriod];
    final int maxUnits = _topProducts.isEmpty
        ? 0
        : _topProducts
            .map<int>((p) => p['units'] as int)
            .reduce((a, b) => a > b ? a : b);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(context),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _metricsByPeriod.keys.map<Widget>((period) {
                  final isSelected = _selectedPeriod == period;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedPeriod = period;
                          _aiState = _metricsByPeriod[period] == null
                              ? _AiRequestState.insufficientData
                              : _AiRequestState.success;
                        });
                      },
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected ? _brandYellow : Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isSelected
                                ? _brandCharcoal
                                : const Color(0xFFCCCCCC),
                            width: isSelected ? 1.2 : 1.0,
                          ),
                        ),
                        child: Text(
                          period,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: _brandCharcoal,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Verified paid orders only • Anonymized summary sent to AI (PDPA 2010)',
              style: TextStyle(
                fontSize: 11.5,
                color: Color(0xFF555555),
              ),
            ),
            const SizedBox(height: 14),
            _buildAiCard(data),
            const SizedBox(height: 20),
            const Text(
              'Sales Summary',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _brandCharcoal,
              ),
            ),
            const SizedBox(height: 10),
            if (data == null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFDDDDDD)),
                ),
                child: const Text(
                  'No sales data found for the selected period.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF555555),
                  ),
                ),
              )
            else ...[
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.8,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _KpiCard(
                    label: 'Verified Sales',
                    value: 'RM${(data['revenue'] as double).toStringAsFixed(2)}',
                    accentColor: _successGreen,
                  ),
                  _KpiCard(
                    label: 'Verified Orders',
                    value: '${data['orders']}',
                    accentColor: _brandCharcoal,
                  ),
                  _KpiCard(
                    label: 'Avg. Order Value',
                    value:
                        'RM${(data['avgOrder'] as double).toStringAsFixed(2)}',
                    accentColor: _brandCharcoal,
                  ),
                  _KpiCard(
                    label: 'Low / Out of Stock',
                    value: '${data['lowStockCount']} items',
                    accentColor: _dangerRed,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Best-Selling Products',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _brandCharcoal,
                ),
              ),
              const SizedBox(height: 12),
              ..._topProducts.map<Widget>((product) {
                final String name = product['name'] as String;
                final int units = product['units'] as int;
                final double revenue = product['revenue'] as double;
                final int stock = product['stock'] as int;
                final bool nearExpiry = product['nearExpiry'] as bool;
                final double progress =
                    maxUnits == 0 ? 0.0 : units / maxUnits;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFEEEEEE)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: _brandCharcoal,
                              ),
                            ),
                          ),
                          Text(
                            'RM${revenue.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _brandCharcoal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          backgroundColor: const Color(0xFFF2F2F2),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            _brandYellow,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$units units sold',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF555555),
                            ),
                          ),
                          Text(
                            stock == 0
                                ? 'Out of stock'
                                : nearExpiry
                                    ? '$stock left • Near Best-Before'
                                    : '$stock left in stock',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: (stock <= 5 || nearExpiry)
                                  ? _dangerRed
                                  : _successGreen,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAiCard(Map<String, dynamic>? data) {
    final isError = _aiState == _AiRequestState.apiError;
    final isInsufficient = _aiState == _AiRequestState.insufficientData;

    final Color bgColor = isError
        ? const Color(0xFFFFF5F5)
        : isInsufficient
            ? const Color(0xFFF5F5F5)
            : const Color(0xFFFFFBEA);
    final Color borderColor = isError
        ? _dangerRed
        : isInsufficient
            ? const Color(0xFFCCCCCC)
            : _brandYellow;

    final String message = isError
        ? 'AI service is currently unavailable or timed out (>15s). Standard '
            'sales summary below remains accessible.'
        : isInsufficient
            ? 'Insufficient sales data for AI analysis in this period.'
            : (data?['summary'] as String? ?? '');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline
                    : isInsufficient
                        ? Icons.info_outline
                        : Icons.auto_awesome,
                size: 18,
                color: isError ? _dangerRed : _brandCharcoal,
              ),
              const SizedBox(width: 6),
              Text(
                isError
                    ? 'AI Insights Unavailable'
                    : isInsufficient
                        ? 'Insufficient Data'
                        : 'AI Sales & Stock Summary',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isError ? _dangerRed : _brandCharcoal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _brandCharcoal,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: _isGenerating ? null : () => _fetchAiInsights(),
              icon: _isGenerating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh, size: 18),
              label: Text(
                _isGenerating
                    ? 'Generating Insights...'
                    : isError
                        ? 'Retry'
                        : 'Refresh AI Insights',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final Color accentColor;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCCCCCC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF555555),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }
}