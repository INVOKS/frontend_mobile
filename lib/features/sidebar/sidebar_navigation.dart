import 'package:flutter/material.dart';

import '../notification/viewmodels/notification_controller.dart';
import 'viewmodels/sidebar_controller.dart';

class SidebarNavigation {
  static const Map<int, String> routes = {
    0: '/home',
    1: '/rooms',
    2: '/inventory',
    3: '/notifications',
    4: '/booking-history',
    5: '/cart',
    6: '/profile',
  };

  static void navigate({
    required BuildContext context,
    required SidebarController controller,
    required int index,
    required int currentIndex,
  }) {
    // Tutup sidebar dahulu.
    controller.closeSidebar();

    // Jika sudah berada di halaman tersebut.
    if (index == currentIndex) return;

    final routeName = routes[index];

    if (routeName == null) return;

    final navigator = Navigator.of(context);

    if (index == 0) {
      navigator.pushNamedAndRemoveUntil(
        '/home',
        (route) => false,
      );
      return;
    }

    if (index == 3) {
      navigator.pushNamed(routeName).then((_) {
        NotificationController.refreshUnreadCount();
      });
      return;
    }

    // Pindah langsung ke halaman yang dipilih.
    navigator.pushNamed(routeName);
  }
}
