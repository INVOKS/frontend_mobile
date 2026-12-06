import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../inventory/views/screens/inventory_detail.dart';
import '../../../room/views/screens/room_detail.dart';
import '../../../room/views/screens/room_schedule.dart';
import '../../models/search_result.dart';
import '../../viewmodels/search_controller.dart';
import '../widgets/search_item_card.dart';
import '../widgets/search_room_card.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final InvoksSearchController _controller = InvoksSearchController();
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _openRoom(SearchResult result) {
    final room = result.room;
    if (room == null) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (detailContext) => RoomDetailScreen(
          room: room,
          buildingName: result.buildingName ?? '',
          floorName: result.floorName ?? '',
          onViewSchedule: () {
            Navigator.of(detailContext).push(
              MaterialPageRoute<void>(
                builder: (_) => RoomScheduleScreen(room: room),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openInventory(SearchResult result) {
    final item = result.inventoryItem;
    if (item == null) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InventoryDetailScreen(item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        elevation: 0,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextField(
              controller: _textController,
              focusNode: _focusNode,
              autofocus: true,
              textAlignVertical: TextAlignVertical.center,
              textInputAction: TextInputAction.search,
              onChanged: _controller.updateQuery,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Cari ruangan atau barang...',
                hintStyle: const TextStyle(fontSize: 12, color: Colors.black45),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 19,
                  color: AppColors.primary,
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                ),
                suffixIcon: _textController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 40,
                        ),
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          color: Colors.black54,
                        ),
                        onPressed: () {
                          _textController.clear();
                          _controller.clearQuery();
                        },
                      )
                    : null,
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (!_controller.hasQuery) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            'Barang/ruangan yang Anda cari\nakan muncul disini',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF333333),
              height: 1.4,
            ),
          ),
        ),
      );
    }

    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _controller.errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      );
    }

    final results = _controller.results;
    final itemResults = results
        .where((r) => r.type == SearchResultType.inventory && r.inventoryItem != null)
        .toList();
    final roomResults = results
        .where((r) => r.type == SearchResultType.room && r.room != null)
        .toList();

    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '0 hasil',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF666666),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(
                  'Tidak ada hasil untuk "${_controller.query.trim()}".',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${results.length} hasil',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF666666),
            ),
          ),
          const SizedBox(height: 14),
          if (itemResults.isNotEmpty) ...[
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 22,
                mainAxisSpacing: 20,
                childAspectRatio: 0.84,
              ),
              itemCount: itemResults.length,
              itemBuilder: (context, index) {
                final result = itemResults[index];
                return SearchItemCard(
                  item: result.inventoryItem!,
                  onTap: () => _openInventory(result),
                );
              },
            ),
          ],
          if (itemResults.isNotEmpty && roomResults.isNotEmpty)
            const SizedBox(height: 20),
          if (roomResults.isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: roomResults.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final result = roomResults[index];
                return SearchRoomCard(
                  room: result.room!,
                  onTap: () => _openRoom(result),
                );
              },
            ),
        ],
      ),
    );
  }
}
