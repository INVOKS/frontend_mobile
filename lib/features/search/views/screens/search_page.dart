import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../inventory/views/screens/inventory_detail.dart';
import '../../../room/views/screens/room_detail.dart';
import '../../../room/views/screens/room_schedule.dart';
import '../../models/search_result.dart';
import '../../viewmodels/search_controller.dart';
import '../widgets/search_result_tile.dart';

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
    _controller.initialize();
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

  void _openResult(SearchResult result) {
    if (result.type == SearchResultType.room && result.room != null) {
      final room = result.room!;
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
      return;
    }

    if (result.type == SearchResultType.inventory &&
        result.inventoryItem != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InventoryDetailScreen(item: result.inventoryItem!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = _controller.results;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextField(
              controller: _textController,
              focusNode: _focusNode,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _controller.updateQuery,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
              decoration: InputDecoration(
                hintText: 'Cari ruangan atau barang...',
                hintStyle: const TextStyle(fontSize: 13, color: Colors.black45),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: AppColors.primary,
                ),
                suffixIcon: _textController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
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
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: SearchFilter.values.map((filter) {
                final selected = _controller.filter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter.label),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    backgroundColor: Colors.grey.shade100,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : Colors.black87,
                      fontSize: 12,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.normal,
                    ),
                    onSelected: (_) => _controller.updateFilter(filter),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1, color: AppColors.tabBarDivider),
          Expanded(
            child: _buildBody(results),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(List<SearchResult> results) {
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

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_off,
                size: 52,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 12),
              Text(
                _controller.query.trim().isEmpty
                    ? 'Belum ada data ruangan atau barang.'
                    : 'Tidak ada hasil untuk "${_controller.query.trim()}".',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final result = results[index];
        return SearchResultTile(
          result: result,
          onTap: () => _openResult(result),
        );
      },
    );
  }
}
