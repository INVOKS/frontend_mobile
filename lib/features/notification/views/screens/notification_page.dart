import 'package:flutter/material.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../../sidebar/sidebar_navigation.dart';

import '../../models/notification_model.dart';
import '../widgets/notification_card.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final SidebarController _sidebarController = SidebarController();

  // Ubah menjadi [] untuk menguji tampilan kosong.
  final List<InvoksNotification> _notifications = [];

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(3);
  }

  @override
  void dispose() {
    _sidebarController.dispose();
    super.dispose();
  }

  void _handleMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 3,
    );
  }

  void _markAsRead(int index) {
    if (_notifications[index].isRead) return;

    setState(() {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
    });
  }

  Widget _buildEmptyState() {
    return Transform.translate(
      offset: const Offset(0, -30),
        child: Center(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 120,
              height: 112,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 108,
                    height: 108,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEAF3FF),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const Icon(
                    Icons.calendar_month_rounded,
                    size: 76,
                    color: Color(0xFF3265AF),
                  ),
                  const Positioned(
                    right: 7,
                    bottom: 5,
                    child: Icon(
                      Icons.access_alarm_rounded,
                      size: 43,
                      color: Color(0xFF58A6F9),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tidak ada notifikasi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationList() {
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: _notifications.length,
      itemBuilder: (context, index) {
        return NotificationCard(
          notification: _notifications[index],
          onTap: () => _markAsRead(index),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
        onSearchPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pencarian belum tersedia.')),
          );
        },
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, size: 22),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'Notifikasi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: _notifications.isEmpty
                    ? _buildEmptyState()
                    : _buildNotificationList(),
              ),
            ],
          ),

          Positioned.fill(
            child: SidebarOverlay(
              controller: _sidebarController,
              onMenuSelected: _handleMenuSelected,
            ),
          ),
        ],
      ),
    );
  }
}
