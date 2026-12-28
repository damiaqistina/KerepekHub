
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:kerepekhub/models/order_model.dart';
import 'package:kerepekhub/providers/cart_provider.dart';
import 'package:kerepekhub/providers/feedback_provider.dart';
import 'package:kerepekhub/providers/notification_provider.dart';
import 'package:kerepekhub/providers/order_provider.dart';
import 'package:kerepekhub/screens/customer/cart/checkout_screen.dart';
import 'package:kerepekhub/screens/customer/cart/location_picker_screen.dart';
import 'package:kerepekhub/screens/customer/catalog_screen.dart';
import 'package:kerepekhub/screens/customer/customer_home_screen.dart';
import 'package:kerepekhub/screens/customer/feedback_screen.dart';
import 'package:kerepekhub/screens/customer/notification_screen.dart';
import 'package:kerepekhub/screens/customer/order_history_screen.dart';
import 'package:kerepekhub/screens/customer/order_tracking_screen.dart';
import 'package:kerepekhub/screens/owner/owner_home_screen.dart';

Widget _wrapWithProviders(Widget child, OrderProvider orderProvider) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
      ChangeNotifierProvider<OrderProvider>.value(value: orderProvider),
      ChangeNotifierProvider<FeedbackProvider>(
        create: (_) => FeedbackProvider(),
      ),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => NotificationProvider(),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});

    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-anon-key',
    );
  });

  group('Core screens smoke tests', () {
    testWidgets('pumps CheckoutScreen', (tester) async {
      final orders = OrderProvider();
      await tester.pumpWidget(
        _wrapWithProviders(const CheckoutScreen(), orders),
      );
      await tester.pump();
      expect(find.byType(CheckoutScreen), findsOneWidget);
    });

    testWidgets('pumps CatalogScreen', (tester) async {
      final orders = OrderProvider();
      await tester.pumpWidget(
        _wrapWithProviders(const CatalogScreen(), orders),
      );
      await tester.pump();
      expect(find.byType(CatalogScreen), findsOneWidget);
    });

    testWidgets('pumps OrderTrackingScreen', (tester) async {
      final orders = OrderProvider();

      final firstOrder = OrderRecord(
        orderId: 'TEST-001',
        orderDate: '28 Dec 2026, 10:00 am',
        deliveryMethod: 'Pickup',
        address: 'Test Address',
        orderStatus: 'Order taken',
        categoryTab: 'Active',
        items: [],
      );

      orders.addOrder(firstOrder);

      await tester.pumpWidget(
        _wrapWithProviders(OrderTrackingScreen(order: firstOrder), orders),
      );
      await tester.pump();

      expect(find.byType(OrderTrackingScreen), findsOneWidget);
    });

    testWidgets('pumps OwnerHomeScreen', (tester) async {
      final orders = OrderProvider();
      await tester.pumpWidget(
        _wrapWithProviders(const OwnerHomeScreen(), orders),
      );
      await tester.pump();
      expect(find.byType(OwnerHomeScreen), findsOneWidget);
    });

    testWidgets('pumps LocationPickerScreen', (tester) async {
      final orders = OrderProvider();
      await tester.pumpWidget(
        _wrapWithProviders(const LocationPickerScreen(), orders),
      );
      await tester.pump();
      expect(find.byType(LocationPickerScreen), findsOneWidget);
    });

    testWidgets('pumps CustomerHomeScreen', (tester) async {
      final orders = OrderProvider();
      await tester.pumpWidget(
        _wrapWithProviders(const CustomerHomeScreen(), orders),
      );
      await tester.pump();
      expect(find.byType(CustomerHomeScreen), findsOneWidget);
    });

    testWidgets('pumps FeedbackScreen', (tester) async {
      final orders = OrderProvider();
      await tester.pumpWidget(
        _wrapWithProviders(const FeedbackScreen(), orders),
      );
      await tester.pump();
      expect(find.byType(FeedbackScreen), findsOneWidget);
    });

    testWidgets('pumps CustomerNotificationsScreen', (tester) async {
      final orders = OrderProvider();
      await tester.pumpWidget(
        _wrapWithProviders(const CustomerNotificationsScreen(), orders),
      );
      await tester.pump();
      expect(find.byType(CustomerNotificationsScreen), findsOneWidget);
    });

    testWidgets('pumps OrderHistoryScreen', (tester) async {
      final orders = OrderProvider();
      await tester.pumpWidget(
        _wrapWithProviders(const OrderHistoryScreen(), orders),
      );
      await tester.pump();
      expect(find.byType(OrderHistoryScreen), findsOneWidget);
    });
  });
}
