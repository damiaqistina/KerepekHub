
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/feedback_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/order_provider.dart';

import 'screens/auth/auth_screen.dart';
import 'screens/customer/catalog_screen.dart';
import 'screens/customer/cart/cart_screen.dart';
import 'screens/customer/customer_home_screen.dart';
import 'screens/customer/feedback_screen.dart';
import 'screens/customer/notification_screen.dart';
import 'screens/customer/order_history_screen.dart';
import 'screens/customer/order_tracking_screen.dart';

import 'screens/owner/ai_analytics_screen.dart';
import 'screens/owner/authentication.dart';
import 'screens/owner/owner_home_screen.dart';
import 'screens/owner/order_processing_screen.dart';
import 'screens/owner/payment_verification_screen.dart';
import 'screens/owner/customer_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  await Supabase.initialize(
    url: 'https://fgdyzsfngcezwqnjutfz.supabase.co',
    publishableKey: 'sb_publishable_zTi6NDgBXP0OGpWRWtW6Dw_hdQW2rEo',
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => FeedbackProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => PaymentProvider()),
      ],
      child: const KerepekHubApp(),
    ),
  );
}

class KerepekHubApp extends StatelessWidget {
  const KerepekHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KerepekHub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFF4C430),
        scaffoldBackgroundColor: Colors.white,
      ),
      initialRoute: '/auth',
      routes: {
        '/auth': (context) => const AuthScreen(),
        '/home': (context) => const CustomerHomeScreen(),
        '/owner-home': (context) => const OwnerHomeScreen(),
        '/owner-orders': (context) => const OrderProcessingScreen(),
        '/notifications': (context) =>
            const CustomerNotificationsScreen(),
        '/menu': (context) => const CatalogScreen(),
        '/order-history': (context) => const OrderHistoryScreen(),
        '/reviews': (context) => const FeedbackScreen(),
        '/payments': (context) =>
            const PaymentVerificationScreen(),
        '/ai-analytics': (context) => const AiAnalyticsScreen(),
        '/owner-customers': (context) =>
            const CustomerListScreen(),
      },
      onUnknownRoute: (settings) =>
          MaterialPageRoute(
            builder: (_) => const AuthScreen(),
          ),
    );
  }
}

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OrderProvider>().loadCustomerOrders();
      }
    });
  }

  void _goToTab(int index) {
  setState(() {
    _currentIndex = index;
  });

  // Refresh customer orders whenever Tracking or Order History is opened.
  if (index == 2 || index == 3) {
    context.read<OrderProvider>().loadCustomerOrders();
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          CatalogScreen(
            onViewCartTap: () => _goToTab(1),
          ),

          CartScreen(
            onBackToCatalog: () => _goToTab(0),
          ),

          Consumer<OrderProvider>(
            builder: (context, orderProvider, child) {
              if (orderProvider.isLoadingCustomerOrders) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (orderProvider.customerOrdersError != null) {
                return Scaffold(
                  appBar: AppBar(
                    title: const Text('Order Tracking'),
                  ),
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            orderProvider.customerOrdersError!,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () {
                              context
                                  .read<OrderProvider>()
                                  .loadCustomerOrders();
                            },
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final activeOrders =
                  orderProvider.getCustomerOrdersByTab('Active');

              if (activeOrders.isEmpty) {
                return Scaffold(
                  appBar: AppBar(
                    title: const Text('Order Tracking'),
                  ),
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 60,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'You have no active orders.',
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => _goToTab(0),
                          child: const Text('Browse Products'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return OrderTrackingScreen(
                order: activeOrders.first,
              );
            },
          ),

          OrderHistoryScreen(
            onBackToHomeTap: () => _goToTab(0),
          ),

          const FeedbackScreen(),
        ],
      ),

      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: _currentIndex,
        onDestinationSelected: _goToTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Catalog',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag),
            label: 'Cart',
          ),
          NavigationDestination(
            icon: Icon(Icons.location_on_outlined),
            selectedIcon: Icon(Icons.location_on),
            label: 'Tracking',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_outline),
            selectedIcon: Icon(Icons.star),
            label: 'Reviews',
          ),
        ],
      ),
    );
  }
}
