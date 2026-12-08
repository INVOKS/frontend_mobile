import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/network/api_client.dart';
import 'core/network/api_exception.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/repositories/auth_repository.dart';
import 'features/auth/views/screens/forgot_pw_1.dart';
import 'features/auth/views/screens/login_screen.dart';
import 'features/booking_history/views/screens/booking_history_page.dart';
import 'features/home/views/screens/homepage.dart';
import 'features/inventory/views/screens/inventory_cart.dart';
import 'features/inventory/views/screens/inventory_page.dart';
import 'features/invoks_ai/views/screens/invoks_ai_page.dart';
import 'features/notification/viewmodels/notification_controller.dart';
import 'features/notification/views/screens/notification_page.dart';
import 'features/profile/viewmodels/profile_controller.dart';
import 'features/profile/views/screens/profile_page.dart';
import 'features/room/views/screens/rooms_page.dart';
import 'features/search/views/screens/search_page.dart';

final GlobalKey<NavigatorState> invoksNavigatorKey = GlobalKey<NavigatorState>();

void configureGlobalUnauthorizedHandler({
  TokenStorage? tokenStorage,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  final storage = tokenStorage ?? TokenStorage();
  final navKey = navigatorKey ?? invoksNavigatorKey;
  ApiClient.globalOnUnauthorized = () async {
    await storage.clear();
    ProfileController.clearSessionProfile();
    NotificationController.clearUnreadCount();
    navKey.currentState?.pushNamedAndRemoveUntil('/login', (_) => false);
  };
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureGlobalUnauthorizedHandler();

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

class InvoksApp extends StatefulWidget {
  const InvoksApp({super.key, this.home});

  final Widget? home;

  @override
  State<InvoksApp> createState() => _InvoksAppState();
}

class _InvoksAppState extends State<InvoksApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      NotificationController.refreshUnreadCount();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'INVOKS',
      navigatorKey: invoksNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,

      // Cek sesi token saat app dibuka; dapat di-override via parameter home di test
      home: widget.home ?? const AuthGateScreen(),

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

class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({
    super.key,
    this.tokenStorage,
    this.authRepository,
  });

  final TokenStorage? tokenStorage;
  final AuthRepository? authRepository;

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  late final TokenStorage _tokenStorage;
  late final AuthRepository _authRepository;
  Widget? _resolvedScreen;

  @override
  void initState() {
    super.initState();
    _tokenStorage = widget.tokenStorage ?? TokenStorage();
    _authRepository = widget.authRepository ?? ApiAuthRepository();
    _resolveInitialSession();
  }

  Future<void> _resolveInitialSession() async {
    final token = await _tokenStorage.getToken();
    if (!mounted) return;

    if (token == null || token.isEmpty) {
      setState(() => _resolvedScreen = const LoginScreen());
      return;
    }

    await ProfileController.hydrateFromStorage(storage: _tokenStorage);

    try {
      await _authRepository.fetchMe();
      await ProfileController.hydrateFromStorage(storage: _tokenStorage);
      NotificationController.refreshUnreadCount(tokenStorage: _tokenStorage);
      if (!mounted) return;
      setState(() => _resolvedScreen = const HomeScreen());
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _tokenStorage.clear();
        ProfileController.clearSessionProfile();
        NotificationController.clearUnreadCount();
        if (!mounted) return;
        setState(() => _resolvedScreen = const LoginScreen());
      } else {
        // Error jaringan / server sementara: tetap masuk dengan data lokal
        if (!mounted) return;
        setState(() => _resolvedScreen = const HomeScreen());
      }
    } catch (_) {
      // Offline: tetap masuk dengan data user tersimpan
      if (!mounted) return;
      setState(() => _resolvedScreen = const HomeScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_resolvedScreen != null) {
      return _resolvedScreen!;
    }

    return const Scaffold(
      backgroundColor: Color(0xFF005B96),
      body: Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
  }
}
