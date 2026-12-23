import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:kerepekhub/screens/owner/authentication.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/feedback_provider.dart';
import 'providers/order_provider.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/customer/catalog_screen.dart';
import 'screens/customer/feedback_screen.dart';
import 'screens/customer/order_history_screen.dart';
import 'screens/owner/payment_verification_screen.dart';
<<<<<<< HEAD
=======
import 'screens/owner/customer_list_screen.dart';
import 'widgets/kerepekhub_app_bar.dart';
>>>>>>> 5275d08 (Ensure Reviews and Analytics screen are connected with real/latest orders, not mock)

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await Supabase.initialize(
<<<<<<< HEAD
    url: dotenv.env['SUPABASE_URL'] ?? '',
    publishableKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
=======
    url: 'https://fgdyzsfngcezwqnjutfz.supabase.co',
    publishableKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZnZHl6c2ZuZ2Nlendxbmp1dGZ6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc4NDYxOTksImV4cCI6MjExMzQyMjE5OX0.STQLSdXVV4tkWLfS335F0NJ8ZYXknzk5_7ZFyEPijEo',
>>>>>>> 5275d08 (Ensure Reviews and Analytics screen are connected with real/latest orders, not mock)
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => FeedbackProvider()),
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
      home: const AuthScreen(),
      routes: {
        '/home': (context) => const CustomerShell(),
        '/payments': (context) => const PaymentVerificationScreen(),
      },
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
  Widget build(BuildContext context) {
<<<<<<< HEAD
    final List<Widget> screens = [
      const CatalogScreen(),
      OrderHistoryScreen(
        onBackToHomeTap: () => setState(() => _currentIndex = 0),
=======
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          CatalogScreen(onViewCartTap: () => _goToTab(1)),
          CartScreen(onBackToCatalog: () => _goToTab(0)),
          Consumer<OrderProvider>(
            builder: (context, orderProvider, child) {
              final activeOrders = orderProvider.orders
                  .where((order) => order.categoryTab == 'Active')
                  .toList();
              if (activeOrders.isEmpty) {
                return Scaffold(
                  appBar: const KerepekHubAppBar(screenName: 'Order Tracking'),
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on_outlined, size: 60),
                        const SizedBox(height: 16),
                        const Text('You have no active orders.'),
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
              return OrderTrackingScreen(order: activeOrders.first);
            },
          ),
          OrderHistoryScreen(onBackToHomeTap: () => _goToTab(0)),
          const FeedbackScreen(),
        ],
>>>>>>> 5275d08 (Ensure Reviews and Analytics screen are connected with real/latest orders, not mock)
      ),
      const FeedbackScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Catalog',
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
