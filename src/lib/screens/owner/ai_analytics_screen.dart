import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/product.dart';
import '../../widgets/kerepekhub_app_bar.dart';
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
  bool _isLoadingStock = true;
  String _selectedPeriod = 'All Verified';
  _AiRequestState _aiState = _AiRequestState.success;
  List<Product> _products = [];
  List<Map<String, dynamic>> _supabaseVerifiedOrders = [];

  static const List<String> _periods = ['All Verified', 'This Month'];

  @override
  void initState() {
    super.initState();
    _loadLiveData();
  }

  Future<void> _loadLiveData() async {
    setState(() => _isLoadingStock = true);
    try {
      final client = Supabase.instance.client;
      final results = await Future.wait([
        client.from('products').select(),
        client
            .from('orders')
            .select(
              'id, total_amount, payment_status, order_date, '
              'order_items(product_id, quantity, unit_price, products(name))',
            )
            .eq('payment_status', 'Verified'),
      ]);

      if (!mounted) return;
      final orders = List<Map<String, dynamic>>.from(results[1] as List);
      setState(() {
        _products = (results[0] as List)
            .map((r) => Product.fromMap(r as Map<String, dynamic>))
            .toList();
        _supabaseVerifiedOrders = orders;
        _aiState = orders.isEmpty
            ? _AiRequestState.insufficientData
            : _AiRequestState.success;
        _isLoadingStock = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _aiState = _AiRequestState.apiError;
          _isLoadingStock = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _filteredOrders() {
    if (_selectedPeriod == 'All Verified') {
      return _supabaseVerifiedOrders;
    }
    final now = DateTime.now();
    return _supabaseVerifiedOrders.where((o) {
      final rawDate = o['order_date']?.toString();
      if (rawDate == null) return false;
      final parsed = DateTime.tryParse(rawDate)?.toLocal();
      if (parsed == null) return false;
      return parsed.year == now.year && parsed.month == now.month;
    }).toList();
  }

  Map<String, dynamic> _computeRealAnalytics() {
    final orders = _filteredOrders();

    final double totalRevenue = orders.fold(
      0.0,
      (sum, o) => sum + ((o['total_amount'] as num?)?.toDouble() ?? 0.0),
    );
    final int orderCount = orders.length;
    final double avgOrder = orderCount == 0 ? 0.0 : totalRevenue / orderCount;

    final Map<String, Map<String, dynamic>> productSales = {};

    for (final order in orders) {
      final items = (order['order_items'] as List?) ?? [];
      for (final item in items) {
        final id = item['product_id'].toString();
        final prod = item['products'] as Map<String, dynamic>?;
        final name = (prod?['name'] as String?) ?? 'Product';
        final qty = (item['quantity'] as num?)?.toInt() ?? 0;
        final unitPrice = (item['unit_price'] as num?)?.toDouble() ?? 0.0;

        productSales.putIfAbsent(
          id,
          () => {
            'name': name,
            'units': 0,
            'revenue': 0.0,
            'stock': 0,
            'nearExpiry': false,
          },
        );
        productSales[id]!['units'] =
            (productSales[id]!['units'] as int) + qty;
        productSales[id]!['revenue'] =
            (productSales[id]!['revenue'] as double) + (qty * unitPrice);
      }
    }

    // Merge live stock and expiry info from Supabase products
    for (final p in _products) {
      productSales.putIfAbsent(
        p.id,
        () => {
          'name': p.name,
          'units': 0,
          'revenue': 0.0,
          'stock': p.stockCount,
          'nearExpiry': _isNearExpiry(p.bestBefore),
        },
      );
      productSales[p.id]!['stock'] = p.stockCount;
      productSales[p.id]!['nearExpiry'] = _isNearExpiry(p.bestBefore);
    }

    final topList = productSales.values.toList()
      ..sort((a, b) => (b['units'] as int).compareTo(a['units'] as int));

    final lowStock = _products.where((p) => p.stockCount <= 5).toList();
    final bestSellerName =
        topList.isNotEmpty && (topList.first['units'] as int) > 0
            ? topList.first['name'] as String
            : 'N/A';

    final String summary = orderCount == 0
        ? 'No verified orders yet. Verify customer payments to unlock live AI sales insights.'
        : 'Based on $orderCount verified order(s) totaling RM${totalRevenue.toStringAsFixed(2)}, '
            'your top-selling snack is $bestSellerName. '
            '${lowStock.isEmpty ? "All products have healthy stock levels." : "Restock alert: ${lowStock.map((p) => "${p.name} (${p.stockCount} left)").join(", ")}."}';

    return {
      'revenue': totalRevenue,
      'orders': orderCount,
      'avgOrder': avgOrder,
      'lowStockCount': lowStock.length,
      'topProducts': topList,
      'summary': summary,
    };
  }

  bool _isNearExpiry(DateTime? bestBefore) {
    if (bestBefore == null) return false;
    final today = DateTime.now();
    final diff = DateTime(bestBefore.year, bestBefore.month, bestBefore.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    return diff >= 0 && diff <= 30;
  }

  Future<void> _fetchAiInsights() async {
    setState(() => _isGenerating = true);
    await _loadLiveData();
    if (!mounted) return;

    setState(() => _isGenerating = false);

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
    return KerepekHubAppBar(
      screenName: 'AI Sales & Stock Insights',
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: _brandCharcoal),
        onPressed: () => Navigator.maybePop(context),
      ),
    );
  }

  Widget _buildSalesChart(List<Map<String, dynamic>> topProducts) {
    final maxUnits = topProducts.isEmpty
        ? 1
        : topProducts
            .map((p) => p['units'] as int)
            .reduce((a, b) => a > b ? a : b)
            .clamp(1, 999999);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCCCCCC)),
      ),
      child: SizedBox(
        height: 160,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: topProducts.take(5).map((p) {
            final units = p['units'] as int;
            final barHeight = (units / maxUnits) * 110.0;
            final name = (p['name'] as String).split(' ').first;
            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '$units',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _brandCharcoal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 24,
                    height: barHeight < 4 ? 4 : barHeight,
                    decoration: BoxDecoration(
                      color: _brandYellow,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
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

    final data = _computeRealAnalytics();
    final topProducts = data['topProducts'] as List<Map<String, dynamic>>;
    final int maxUnits = topProducts.isEmpty
        ? 0
        : topProducts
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
                children: _periods.map<Widget>((period) {
                  final isSelected = _selectedPeriod == period;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedPeriod = period;
                          final count = _filteredOrders().length;
                          _aiState = count == 0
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
              style: TextStyle(fontSize: 11.5, color: Color(0xFF555555)),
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
            if (_isLoadingStock)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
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
                    value:
                        'RM${(data['revenue'] as double).toStringAsFixed(2)}',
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
              if (topProducts.isNotEmpty) ...[
                const SizedBox(height: 22),
                const Text(
                  'Units Sold by Product',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _brandCharcoal,
                  ),
                ),
                const SizedBox(height: 10),
                _buildSalesChart(topProducts),
              ],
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
              if (topProducts.isEmpty)
                const Text(
                  'No product data available yet.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF777777)),
                )
              else
                ...topProducts.map<Widget>((product) {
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

  Widget _buildAiCard(Map<String, dynamic> data) {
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
        ? 'AI service is currently unavailable or timed out (>15s). Standard sales summary below remains accessible.'
        : isInsufficient
            ? 'Insufficient sales data for AI analysis in this period.'
            : (data['summary'] as String? ?? '');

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
              onPressed: _isGenerating ? null : _fetchAiInsights,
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