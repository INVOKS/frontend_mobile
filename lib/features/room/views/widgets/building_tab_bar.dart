import 'package:flutter/material.dart';

class BuildingTabBar extends StatelessWidget implements PreferredSizeWidget {
  const BuildingTabBar({
    super.key,
    required this.tabController,
    required this.labels,
  });

  final TabController tabController;
  final List<String> labels;

  @override
  Size get preferredSize => const Size.fromHeight(52);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      color: Colors.white,
      child: TabBar(
        controller: tabController,
        tabs: labels
            .map(
              (label) => Tab(
                child: Text(
                  'GEDUNG ${label.toUpperCase()}',
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            )
            .toList(),
        labelColor: const Color(0xFF424242),
        unselectedLabelColor: const Color(0xFF9A9A9A),

        // Garis aktif seperti Figma
        indicatorColor: const Color(0xFF555555),
        indicatorWeight: 4,
        indicatorSize: TabBarIndicatorSize.tab,

        dividerColor: const Color(0xFFD5D5D5),
        dividerHeight: 1.5,

        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }
}
