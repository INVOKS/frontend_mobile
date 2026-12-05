import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/views/screens/forgot_pw_1.dart';
import 'features/auth/views/screens/login_screen.dart';
import 'features/booking_history/views/screens/booking_history_page.dart';
import 'features/home/views/screens/homepage.dart';
import 'features/room/views/screens/rooms_page.dart';
import 'features/inventory/views/screens/inventory_page.dart';
import 'features/inventory/views/screens/inventory_cart.dart';
import 'features/profile/views/screens/profile_page.dart';
import 'features/notification/views/screens/notification_page.dart';
import 'features/invoks_ai/views/screens/invoks_ai_page.dart';
import 'features/search/views/screens/search_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0xFF005B96),
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const InvoksApp());
}

class InvoksApp extends StatelessWidget {
  const InvoksApp({super.key, this.home});

  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'INVOKS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,

      // Default halaman pertama
      home: home ?? const LoginScreen(),

      routes: {
        '/home': (context) => const HomeScreen(),
        '/rooms': (context) => const RoomsScreen(),
        '/inventory': (context) => const InventoryPage(),
        '/booking-history': (context) => const BookingHistoryScreen(),
        '/cart': (context) => const InventoryCartScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/login': (context) => const LoginScreen(),
        '/forgot-password': (context) => const ForgotPw1Screen(),
        '/notifications': (context) => const NotificationPage(),
        '/invoks-ai': (context) => const InvoksAiPage(),
        '/search': (context) => const SearchPage(),
      },
    );
  }
}
