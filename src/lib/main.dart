import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/feedback_provider.dart';
import 'providers/order_provider.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/customer/catalog_screen.dart';
import 'screens/customer/customer_home_screen.dart';
import 'screens/customer/feedback_screen.dart';
import 'screens/customer/order_history_screen.dart';
import 'screens/owner/ai_analytics_screen.dart';
import 'screens/owner/authentication.dart';
import 'screens/owner/owner_home_screen.dart';
import 'screens/owner/payment_verification_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? '',
    publishableKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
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
      initialRoute: '/auth',
      routes: {
        '/auth': (context) => const AuthScreen(),
        '/home': (context) => const CustomerHomeScreen(),
        '/owner-home': (context) => const OwnerHomeScreen(),
        '/menu': (context) => const CatalogScreen(),
        '/order-history': (context) => const OrderHistoryScreen(),
        '/reviews': (context) => const FeedbackScreen(),
        '/payments': (context) => const PaymentVerificationScreen(),
        '/ai-analytics': (context) => const AiAnalyticsScreen(),
      },
      onUnknownRoute: (settings) => MaterialPageRoute(
        builder: (_) => const AuthScreen(),
      ),
    );
  }
}