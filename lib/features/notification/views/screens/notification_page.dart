import 'package:flutter/material.dart';

import '../../../booking_history/views/screens/booking_history_detail.dart';
import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../../sidebar/sidebar_navigation.dart';

import '../../models/notification_model.dart';
import '../../viewmodels/notification_controller.dart';
import '../widgets/notification_card.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key, this.controller});

  final NotificationController? controller;

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final SidebarController _sidebarController = SidebarController();
  final ScrollController _scrollController = ScrollController();
  late final NotificationController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(3);
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? NotificationController();
    _controller.addListener(_onChanged);
    _scrollController.addListener(_onScroll);
    _controller.loadInitial();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 150) {
      _controller.loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _controller.removeListener(_onChanged);
    if (_ownsController) {
      _controller.dispose();
    }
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

  Future<void> _onNotificationTap(InvoksNotification notification) async {
    final ok = await _controller.markReadOptimistic(notification);
    if (!mounted) return;
    if (!ok && _controller.actionError != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_controller.actionError!)));
    }

    final refId = notification.referenceId;
    final refType = notification.referenceType;
    if (refId == null || refId <= 0 || refType == null) return;

    if (refType == 'room_booking') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BookingHistoryDetailScreen.room(
            roomBookingId: refId,
          ),
        ),
      );
    } else if (refType == 'item_borrowing') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BookingHistoryDetailScreen.item(
            itemBorrowingId: refId,
          ),
        ),
      );
    }
  }

  Future<void> _onMarkAllRead() async {
    final ok = await _controller.markAllRead();
    if (!mounted) return;
    if (!ok && _controller.actionError != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_controller.actionError!)));
    }
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.55,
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
                  'Belum ada notifikasi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBodyContent() {
    switch (_controller.state) {
      case NotificationLoadState.idle:
      case NotificationLoadState.loading:
        return const Center(child: CircularProgressIndicator());
      case NotificationLoadState.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _controller.errorMessage ?? 'Gagal memuat notifikasi.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => _controller.loadInitial(force: true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF005B96),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        );
      case NotificationLoadState.empty:
        return RefreshIndicator(
          onRefresh: () => _controller.loadInitial(force: true),
          child: _buildEmptyState(),
        );
      case NotificationLoadState.success:
        final items = _controller.notifications;
        return RefreshIndicator(
          onRefresh: () => _controller.loadInitial(force: true),
          child: ListView.builder(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: items.length + (_controller.isLoadingMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= items.length) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return NotificationCard(
                notification: items[index],
                onTap: () => _onNotificationTap(items[index]),
              );
            },
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = _controller.notifications.any((n) => !n.isRead) ||
        notificationUnreadCountNotifier.value > 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, size: 22),
                    ),
                    const SizedBox(width: 5),
                    const Expanded(
                      child: Text(
                        'Notifikasi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    if (hasUnread)
                      TextButton(
                        onPressed:
                            _controller.isMarkingAll ? null : _onMarkAllRead,
                        child: const Text(
                          'Tandai semua dibaca',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF005B96),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua', style: TextStyle(fontSize: 12)),
                      selected: _controller.filter == NotificationFilter.all,
                      onSelected: (_) =>
                          _controller.setFilter(NotificationFilter.all),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Belum dibaca',
                          style: TextStyle(fontSize: 12)),
                      selected: _controller.filter == NotificationFilter.unread,
                      onSelected: (_) =>
                          _controller.setFilter(NotificationFilter.unread),
                    ),
                  ],
                ),
              ),
              Expanded(child: _buildBodyContent()),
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
