import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe_mobile/features/booking_history/repositories/booking_history_repository.dart';
import 'package:fe_mobile/features/booking_history/viewmodels/booking_history_controller.dart';
import 'package:fe_mobile/features/booking_history/views/screens/booking_history_detail.dart';
import 'package:fe_mobile/features/home/models/home_favorites.dart';
import 'package:fe_mobile/features/home/repositories/home_repository.dart';
import 'package:fe_mobile/features/home/viewmodels/home_controller.dart';
import 'package:fe_mobile/features/inventory/models/inventory_item.dart';
import 'package:fe_mobile/features/inventory/repositories/inventory_repository.dart';
import 'package:fe_mobile/features/inventory/viewmodels/inventory_controller.dart';
import 'package:fe_mobile/features/inventory/views/screens/inventory_detail.dart';
import 'package:fe_mobile/features/sidebar/sidebar.dart';
import 'package:fe_mobile/features/sidebar/views/widgets/sidebar_menu_item.dart';
import 'package:fe_mobile/main.dart';
import 'package:fe_mobile/features/home/views/screens/homepage.dart';
import 'package:fe_mobile/features/home/views/widgets/floating_ai_button.dart';
import 'package:fe_mobile/features/home/views/widgets/home_app_bar.dart';
import 'package:fe_mobile/features/notification/viewmodels/notification_controller.dart';
import 'package:fe_mobile/features/search/views/screens/search_page.dart';

void main() {
  setUp(() {
    BookingHistoryController.testRepositoryFactory =
        () => DummyBookingHistoryRepository();
    HomeController.testRepositoryFactory = () => DummyHomeRepository();
  });

  tearDown(() {
    BookingHistoryController.testRepositoryFactory = null;
    HomeController.testRepositoryFactory = null;
  });
  testWidgets('homepage displays both favorite sections', (tester) async {
    await tester.pumpWidget(const InvoksApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Top 3 Ruangan Favorit'), findsOneWidget);
    expect(find.text('Top 3 Barang Favorit'), findsOneWidget);
  });

  testWidgets('sidebar opens and closes from outside tap', (tester) async {
    await tester.pumpWidget(const InvoksApp(home: HomeScreen()));

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();

    expect(find.text('Keranjang barang'), findsOneWidget);

    await tester.tapAt(const Offset(700, 400));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(780, 30));
    await tester.pumpAndSettle();

    expect(find.byType(SearchPage), findsOneWidget);
  });

  testWidgets('navigates to booking history from sidebar and back to home',
      (tester) async {
    await tester.pumpWidget(const InvoksApp(home: HomeScreen()));

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.text('RUANGAN'), findsOneWidget);
    expect(find.text('BARANG'), findsOneWidget);
    expect(find.text('Pilih Kategori'), findsOneWidget);
    expect(find.text('#001'), findsOneWidget);

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();

    expect(find.text('Top 3 Ruangan Favorit'), findsOneWidget);
  });

  testWidgets('booking history tabs toggle correctly', (tester) async {
    await tester.pumpWidget(const InvoksApp(home: HomeScreen()));

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.text('#001'), findsOneWidget);

    await tester.tap(find.text('BARANG'));
    await tester.pumpAndSettle();
    expect(find.text('Sofa Vokasi'), findsWidgets);
    expect(find.text('Seminar AI Beyond Limits'), findsNothing);

    await tester.tap(find.text('RUANGAN'));
    await tester.pumpAndSettle();
    expect(find.text('Seminar AI Beyond Limits'), findsOneWidget);
    expect(find.text('Sofa Vokasi'), findsNothing);
  });

  testWidgets('booking history filter dropdown filters upcoming and completed',
      (tester) async {
    await tester.pumpWidget(const InvoksApp(home: HomeScreen()));

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    // Default: both upcoming and completed visible
    expect(find.text('#001'), findsOneWidget);
    expect(find.text('#002'), findsOneWidget);
    expect(find.text('Seminar AI Beyond Limits'), findsOneWidget);
    expect(find.text('Rapat TI Charity'), findsOneWidget);

    // Select "Mendatang"
    await tester.tap(find.text('Pilih Kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mendatang').last);
    await tester.pumpAndSettle();

    // Only upcoming
    expect(find.text('#001'), findsOneWidget);
    expect(find.text('Seminar AI Beyond Limits'), findsOneWidget);
    expect(find.text('#002'), findsNothing);
    expect(find.text('Rapat TI Charity'), findsNothing);

    // Select "Selesai"
    await tester.tap(find.text('Mendatang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesai').last);
    await tester.pumpAndSettle();

    // Only completed
    expect(find.text('#002'), findsOneWidget);
    expect(find.text('Rapat TI Charity'), findsOneWidget);
    expect(find.text('#001'), findsNothing);
    expect(find.text('Seminar AI Beyond Limits'), findsNothing);
  });

  testWidgets('booking card displays all required details', (tester) async {
    await tester.pumpWidget(const InvoksApp(home: HomeScreen()));

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.text('#001'), findsOneWidget);
    expect(find.text('Seminar AI Beyond Limits'), findsOneWidget);
    expect(find.text('BNI'), findsWidgets);
    expect(find.text('B02'), findsOneWidget);
    expect(find.text('Basement'), findsOneWidget);
    expect(find.text('30 orang'), findsOneWidget);
    expect(find.text('13.00 - 17.00'), findsWidgets);
    expect(find.text('Detail Ruangan'), findsWidgets);
  });

  testWidgets('booking history renders without overflow on mobile screen size',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const InvoksApp(home: HomeScreen()));

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'sidebar layout starts below app bar with correct dimensions and padding',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const InvoksApp(home: HomeScreen()));

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();

    final appBarBottom = tester.getBottomLeft(find.byType(HomeAppBar)).dy;
    final sidebarTop = tester.getTopLeft(find.byType(InvoksSidebar)).dy;
    final sidebarBottom = tester.getBottomLeft(find.byType(InvoksSidebar)).dy;
    final sidebarSize = tester.getSize(find.byType(InvoksSidebar));
    final berandaTop = tester.getTopLeft(find.text('Beranda')).dy;

    // 1. Sidebar starts at or below the bottom of the existing app bar
    expect(sidebarTop, equals(appBarBottom));

    // 2. Sidebar fills only the body area below app bar down to screen bottom
    expect(sidebarBottom, equals(915.0));

    // 3. Sidebar width is ~58-60% of phone screen width (412 * 0.59 = ~243 px)
    expect(sidebarSize.width, closeTo(412 * 0.59, 1.0));

    // 4. First menu item "Beranda" has proper top padding (~12-16 px below sidebar top)
    final topPadding = berandaTop - sidebarTop;
    expect(topPadding, inInclusiveRange(12.0, 30.0));

    // 5. "Beranda" is fully visible and rendered
    expect(find.text('Beranda'), findsOneWidget);
  });

  testWidgets(
      'Home background, FloatingAiButton, and open Sidebar fill full viewport height even with short content',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    HomeController.testRepositoryFactory = () => _EmptyHomeRepository();

    await tester.pumpWidget(const InvoksApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    final appBarBottom = tester.getBottomLeft(find.byType(HomeAppBar)).dy;
    final refreshTop = tester.getTopLeft(find.byType(RefreshIndicator)).dy;
    final refreshBottom = tester.getBottomLeft(find.byType(RefreshIndicator)).dy;
    final aiBtnBottom = tester.getBottomRight(find.byType(FloatingAiButton)).dy;

    expect(refreshTop, equals(appBarBottom));
    expect(refreshBottom, equals(915.0));
    expect(aiBtnBottom, equals(915.0 - 20.0));

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();

    final sidebarTop = tester.getTopLeft(find.byType(InvoksSidebar)).dy;
    final sidebarBottom = tester.getBottomLeft(find.byType(InvoksSidebar)).dy;
    final overlayBottom = tester.getBottomLeft(find.byType(SidebarOverlay)).dy;

    expect(sidebarTop, equals(appBarBottom));
    expect(sidebarBottom, equals(915.0));
    expect(overlayBottom, equals(915.0));
  });

  testWidgets(
      'InventoryDetailScreen menu icon opens real Sidebar without placeholder SnackBar',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final detailController =
        InventoryDetailController(repository: DummyInventoryRepository());
    addTearDown(detailController.dispose);

    const sampleItem = InventoryItem(
      id: '16',
      numericId: 16,
      name: 'Kursi Lipat',
    );

    await tester.pumpWidget(
      InvoksApp(
        home: InventoryDetailScreen(
          itemId: 16,
          item: sampleItem,
          controller: detailController,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();

    expect(find.text('Menu sidebar akan dibuka.'), findsNothing);
    expect(find.byType(InvoksSidebar), findsOneWidget);
    expect(find.text('Keranjang barang'), findsOneWidget);
    expect(tester.getBottomLeft(find.byType(InvoksSidebar)).dy, equals(915.0));
    expect(tester.getBottomLeft(find.byType(SidebarOverlay)).dy, equals(915.0));
  });

  testWidgets(
      'BookingHistoryDetailScreen menu icon opens real Sidebar full height',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const InvoksApp(
        home: BookingHistoryDetailScreen.room(roomBookingId: 1),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();

    expect(find.text('Menu sidebar akan dibuka.'), findsNothing);
    expect(find.byType(InvoksSidebar), findsOneWidget);
    expect(find.text('Keranjang barang'), findsOneWidget);
    expect(tester.getBottomLeft(find.byType(InvoksSidebar)).dy, equals(915.0));
    expect(tester.getBottomLeft(find.byType(SidebarOverlay)).dy, equals(915.0));
  });

  testWidgets(
      'HomeAppBar has no notification bell and Sidebar Notifikasi shows unread badge cleanly',
      (tester) async {
    NotificationController.clearUnreadCount();
    addTearDown(NotificationController.clearUnreadCount);

    await tester.pumpWidget(const InvoksApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    // App bar has menu and search, but no notification bell
    expect(find.byTooltip('Buka menu'), findsOneWidget);
    expect(find.byTooltip('Cari'), findsOneWidget);
    expect(find.byTooltip('Notifikasi'), findsNothing);
    expect(find.byIcon(Icons.notifications_outlined), findsNothing);

    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();

    // 0 unread -> badge hidden
    final notifikasiItem = find.ancestor(
      of: find.text('Notifikasi'),
      matching: find.byType(SidebarMenuItem),
    );
    expect(notifikasiItem, findsOneWidget);
    expect(
      find.descendant(of: notifikasiItem, matching: find.text('0')),
      findsNothing,
    );

    // 7 unread -> badge '7' shown
    notificationUnreadCountNotifier.value = 7;
    await tester.pump();
    expect(
      find.descendant(of: notifikasiItem, matching: find.text('7')),
      findsOneWidget,
    );

    // > 99 unread -> badge '99+' shown
    notificationUnreadCountNotifier.value = 120;
    await tester.pump();
    expect(
      find.descendant(of: notifikasiItem, matching: find.text('99+')),
      findsOneWidget,
    );
  });
}

class _EmptyHomeRepository implements HomeRepository {
  @override
  Future<HomeFavorites> fetchFavorites({int limit = 3}) async {
    return const HomeFavorites(rooms: [], items: []);
  }
}