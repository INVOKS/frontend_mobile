import 'package:flutter/material.dart' hide SearchController;

import '../../../../core/theme/app_colors.dart';
import '../../../inventory/views/screens/inventory_detail.dart';
import '../../../room/views/screens/room_detail.dart';
import '../../models/search_result.dart';
import '../../viewmodels/search_controller.dart';
import '../widgets/search_result_tile.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.controller});

  final InvoksSearchController? controller;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final InvoksSearchController _controller;
  late final bool _ownsController;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? InvoksSearchController();
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _openResult(SearchResult result) {
    if (result.type == SearchResultType.room) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoomDetailScreen(
            roomId: result.id > 0 ? result.id : null,
            room: result.room,
            buildingName: result.buildingName ?? '',
            floorName: result.floorName ?? '',
          ),
        ),
      );
      return;
    }

    if (result.type == SearchResultType.item) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InventoryDetailScreen(
            itemId: result.id > 0 ? result.id : null,
            item: result.inventoryItem,
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Detail ${result.title} (ID: ${result.id}) tersedia setelah modul ${result.type == SearchResultType.room ? "ruangan" : "barang"} terintegrasi.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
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
            child: _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_controller.state) {
      case SearchState.idle:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search,
                  size: 52,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 12),
                Text(
                  'Ketik minimal 2 karakter untuk mencari ruangan atau barang.',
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

      case SearchState.loading:
        return const Center(child: CircularProgressIndicator());

      case SearchState.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Colors.red.shade400,
                ),
                const SizedBox(height: 12),
                Text(
                  _controller.errorMessage ??
                      'Gagal memuat data pencarian. Silakan coba lagi.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _controller.retry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );

      case SearchState.empty:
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
                  "Tidak ada hasil untuk '${_controller.query.trim()}'.",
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

      case SearchState.partialError:
      case SearchState.success:
        final rooms = _controller.rooms;
        final items = _controller.items;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_controller.state == SearchState.partialError)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: Colors.orange.shade800,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _controller.partialErrorMessage ??
                            'Sebagian hasil gagal dimuat',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade900,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _controller.retry,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            if (rooms.isNotEmpty) ...[
              _buildSectionHeader('Ruangan'),
              for (final r in rooms)
                SearchResultTile(
                  result: r,
                  onTap: () => _openResult(r),
                ),
            ],
            if (items.isNotEmpty) ...[
              if (rooms.isNotEmpty) const SizedBox(height: 8),
              _buildSectionHeader('Barang'),
              for (final i in items)
                SearchResultTile(
                  result: i,
                  onTap: () => _openResult(i),
                ),
            ],
            if (rooms.isEmpty && items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 32),
                child: Text(
                  "Tidak ada hasil untuk '${_controller.query.trim()}'.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
          ],
        );
    }
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
