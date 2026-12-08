import 'package:flutter/material.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../sidebar_navigation.dart';
import '../../viewmodels/sidebar_controller.dart';
import 'sidebar_overlay.dart';

class SidebarScaffold extends StatefulWidget {
  const SidebarScaffold({
    super.key,
    required this.selectedMenuIndex,
    required this.body,
    this.currentRouteIndex,
    this.backgroundColor = const Color(0xFFF8F8F8),
  });

  final int selectedMenuIndex;
  final int? currentRouteIndex;
  final Color backgroundColor;
  final Widget body;

  @override
  State<SidebarScaffold> createState() => _SidebarScaffoldState();
}

class _SidebarScaffoldState extends State<SidebarScaffold> {
  final SidebarController _sidebarController = SidebarController();

  @override
  void initState() {
    super.initState();
    _sidebarController.selectMenu(widget.selectedMenuIndex);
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
      currentIndex: widget.currentRouteIndex ?? widget.selectedMenuIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.backgroundColor,
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
      ),
      body: SizedBox.expand(
        child: Stack(
          children: [
            Positioned.fill(child: widget.body),
            Positioned.fill(
              child: SidebarOverlay(
                controller: _sidebarController,
                onMenuSelected: _handleMenuSelected,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
