import 'package:flutter/material.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/views/widgets/sidebar.dart';
import '../../models/inventory_item.dart';
import '../../viewmodels/inventory_controller.dart';
import 'inventory_booking_form.dart';
import '../../viewmodels/inventory_cart_controller.dart';

class InventoryScheduleScreen extends StatefulWidget {
  const InventoryScheduleScreen({
    super.key,
    required this.item,
    required this.unitCode,
    this.unit,
    this.initialSchedule,
    this.controller,
  });

  final InventoryItem item;
  final String unitCode;
  final InventoryUnit? unit;
  final Map<DateTime, List<int>>? initialSchedule;
  final InventoryScheduleController? controller;

  @override
  State<InventoryScheduleScreen> createState() =>
      _InventoryScheduleScreenState();
}

class _InventoryScheduleScreenState extends State<InventoryScheduleScreen> {
  final SidebarController _sidebarController = SidebarController();
  late final InventoryScheduleController _controller;
  late final bool _ownsController;

  static const Color blue = Color(0xFF005B96);
  static const Color yellow = Color(0xFFFFF2A0);
  static const Color red = Color(0xFFE72919);
  static const Color green = Color(0xFF00B528);

  static const List<String> monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> dayNames = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  late DateTime _visibleMonth;

  // 0 = pemilihan tanggal, 1 = pemilihan jam
  int _step = 0;

  InventoryUnit? get _resolvedUnit =>
      widget.unit ??
      widget.item.units
          .where((u) => u.code == widget.unitCode)
          .cast<InventoryUnit?>()
          .firstOrNull;

  int get _unitId => _resolvedUnit?.id ?? 0;

  @override
  void initState() {
    super.initState();

    _ownsController = widget.controller == null;
    _controller = widget.controller ?? InventoryScheduleController();
    _controller.addListener(_onChanged);

    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);

    if (widget.initialSchedule != null && widget.initialSchedule!.isNotEmpty) {
      _controller.seedInitialSchedule(widget.initialSchedule);
      if (_controller.selectedDates.isNotEmpty) {
        _visibleMonth = DateTime(
          _controller.selectedDates.first.year,
          _controller.selectedDates.first.month,
        );
        _step = 1;
      }
    }

    _sidebarController.selectMenu(2);
    if (_unitId > 0) {
      _controller.loadMonth(_unitId, _visibleMonth).then((_) {
        if (mounted && _step == 1) {
          _controller.loadSelectedDatesAvailability(_unitId);
        }
      });
    }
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
    _sidebarController.dispose();
    super.dispose();
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _isFurniture {
    final slug = widget.item.category?.slug.toLowerCase() ?? '';
    final name = widget.item.category?.name.toLowerCase() ?? '';
    return slug.contains('furnitur') ||
        name.contains('furnitur') ||
        widget.item.id.startsWith('FR');
  }

  bool get _hasDates => _controller.hasDates;

  bool get _hasCompleteHours => _controller.hasCompleteHours;

  bool _isHourUnavailable(DateTime date, int hour) {
    if (!_controller.bookable) return true;
    final slots = _controller.getDaySlots(date);
    final slot = slots.where((s) => s.hour == hour).firstOrNull;
    if (slot == null) return true;
    return !slot.isAvailable;
  }

  bool _isDateUnavailable(DateTime date) => !_controller.isDateSelectable(date);

  // ========================================
  // PEMILIHAN TANGGAL
  // ========================================

  void _changeMonth(int offset) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + offset);
    final current = DateTime(_today.year, _today.month);

    if (!_controller.canNavigateToMonth(next, current)) return;

    setState(() {
      _visibleMonth = next;
    });
    if (_unitId > 0) {
      _controller.loadMonth(_unitId, _visibleMonth);
    }
  }

  void _toggleDate(DateTime date) {
    _controller.toggleDate(date);
  }

  Future<void> _continueToHours() async {
    if (!_hasDates) return;

    setState(() {
      _step = 1;
    });
    if (_unitId > 0) {
      await _controller.loadSelectedDatesAvailability(_unitId);
    }
  }

  // ========================================
  // PEMILIHAN JAM
  // ========================================

  void _toggleHour(DateTime date, int hour) {
    final err = _controller.toggleHour(date, hour);
    if (err != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(err)));
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String _formatHour(int hour) {
    final start = hour.toString().padLeft(2, '0');
    final end = (hour + 1).toString().padLeft(2, '0');

    return '$start.00 - $end.00';
  }

  // ========================================
  // TOMBOL AKSI
  // ========================================

  void _handleCancel() {
    if (_step == 1) {
      setState(() {
        _step = 0;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _openBookingForm() async {
    if (!_hasCompleteHours) return;

    final schedule = _controller.buildScheduleMap();
    final shouldRefresh = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => InventoryBookingFormScreen(
          item: widget.item,
          unit: _resolvedUnit,
          unitCode: widget.unitCode,
          selectedSchedule: schedule,
        ),
      ),
    );

    if (shouldRefresh == true && mounted && _unitId > 0) {
      await _controller.refreshAll(_unitId, _visibleMonth);
    }
  }

  void _addToCart() {
    if (!_hasCompleteHours) return;

    final schedule = _controller.buildScheduleMap();

    final err = InventoryCartController.instance.addOrUpdate(
      item: widget.item,
      unit: _resolvedUnit,
      unitCode: widget.unitCode,
      schedule: schedule,
    );

    if (err != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(err)));
      return;
    }

    Navigator.of(context).pop(true);
  }

  void _handleMenuSelected(int index) {
    _sidebarController.closeSidebar();

    if (index == 2) {
      Navigator.of(context).pop();
      return;
    }

    final routes = <int, String>{
      0: '/home',
      1: '/rooms',
      4: '/booking-history',
    };

    final route = routes[index];

    if (route != null) {
      Navigator.of(context).pushNamed(route);
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Halaman belum tersedia.')));
  }

  // ========================================
  // TAMPILAN UTAMA
  // ========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: HomeAppBar(
        onMenuPressed: _sidebarController.openSidebar,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildCategoryTabs(),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Column(
                    children: [
                      _buildPageTitle(),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 360),
                            child: _buildScheduleCard(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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

  Widget _buildCategoryTabs() {
    return Row(
      children: [
        _buildCategoryTab('FURNITUR', _isFurniture),
        _buildCategoryTab('ELEKTRONIK', !_isFurniture),
      ],
    );
  }

  Widget _buildCategoryTab(String label, bool active) {
    return Expanded(
      child: Column(
        children: [
          SizedBox(
            height: 44,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: active ? const Color(0xFF424242) : Colors.grey,
                ),
              ),
            ),
          ),
          Container(
            height: 5,
            color: active ? const Color(0xFF424242) : const Color(0xFFCCCCCC),
          ),
        ],
      ),
    );
  }

  Widget _buildPageTitle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
      child: Row(
        children: [
          IconButton(
            onPressed: _handleCancel,
            icon: const Icon(Icons.arrow_back),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
          const SizedBox(width: 12),
          const Text(
            'Jadwal Barang',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  // ========================================
  // CARD JADWAL
  // ========================================

  Widget _buildScheduleCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.17),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.item.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  widget.unitCode,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          if (_step == 0) _buildDateStep() else _buildTimeStep(),

          const Divider(height: 1),

          _buildBottomButtons(),
        ],
      ),
    );
  }

  // ========================================
  // TAHAP 1: KALENDER
  // ========================================

  Widget _buildDateStep() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(13),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Pilih tanggal (maksimal 2 hari)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),

        const Divider(height: 1),

        Padding(padding: const EdgeInsets.all(10), child: _buildCalendar()),

        const Divider(height: 1, thickness: 1, color: Color(0xFFD9D9D9)),

        Container(
          width: double.infinity,
          height: 28,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            _hasDates
                ? 'Dipilih: ${_controller.selectedDates.map(_formatDate).join(', ')}'
                : 'Silakan pilih tanggal terlebih dahulu',
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 10, color: Colors.black87),
          ),
        ),

        const Divider(height: 1, thickness: 1, color: Color(0xFFD9D9D9)),

        _buildLegend(),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildCalendar() {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);

    final daysInMonth = DateUtils.getDaysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );

    final leading = firstDay.weekday - 1;

    final totalCells = ((leading + daysInMonth + 6) ~/ 7) * 7;

    final currentMonth = DateTime(_today.year, _today.month);
    final nextMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1);
    final canGoNext = _controller.canNavigateToMonth(nextMonth, currentMonth);

    return Column(
      children: [
        if (!_controller.bookable)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'Unit barang sedang tidak dapat dipinjam.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.red),
            ),
          ),
        if (_controller.errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              _controller.errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.red),
            ),
          ),
        if (_controller.isLoadingMonth)
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        Row(
          children: [
            IconButton(
              onPressed: _visibleMonth.isAfter(currentMonth)
                  ? () => _changeMonth(-1)
                  : null,
              icon: const Icon(Icons.chevron_left, size: 20),
            ),

            Expanded(
              child: Text(
                '${monthNames[_visibleMonth.month - 1]} '
                '${_visibleMonth.year}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            IconButton(
              onPressed: canGoNext ? () => _changeMonth(1) : null,
              icon: const Icon(Icons.chevron_right, size: 20),
            ),
          ],
        ),

        Row(
          children: dayNames.map((name) {
            return Expanded(
              child: Center(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey,
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 5),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: totalCells,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, index) {
            final dayNumber = index - leading + 1;

            if (dayNumber < 1 || dayNumber > daysInMonth) {
              return const SizedBox.shrink();
            }

            final date = DateTime(
              _visibleMonth.year,
              _visibleMonth.month,
              dayNumber,
            );

            return _buildCalendarDay(date);
          },
        ),
      ],
    );
  }

  Widget _buildCalendarDay(DateTime date) {
    final key = formatDateKey(date);
    final selected =
        _controller.selectedDates.any((d) => formatDateKey(d) == key);
    final info = _controller.getMonthDay(date);
    final unavailable = _isDateUnavailable(date);

    Color background = Colors.white;
    Color foreground = Colors.black87;

    if (!_controller.bookable || info?.status == RoomMonthDayStatus.past) {
      background = Colors.grey.shade200;
      foreground = Colors.grey.shade500;
    } else if (unavailable) {
      background = red;
      foreground = Colors.white;
    } else if (selected) {
      background = blue;
      foreground = Colors.white;
    } else if (info?.status == RoomMonthDayStatus.limited) {
      background = yellow;
    }

    return InkWell(
      onTap: unavailable ? null : () => _toggleDate(date),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(6),
          border: selected ? Border.all(color: blue, width: 2) : null,
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            color: foreground,
          ),
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _legendItem(const Color(0xFFFFFF00), 'Tersedia terbatas'),
          const SizedBox(height: 2),
          _legendItem(const Color(0xFFFF2020), 'Tidak tersedia'),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 13,
          height: 13,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.black, width: 1),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black)),
      ],
    );
  }

  // ========================================
  // TAHAP 2: JAM PER TANGGAL
  // ========================================

  Widget _buildTimeStep() {
    if (_controller.isLoadingDay) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      children: _controller.selectedDates.map((date) {
        return _buildHoursForDate(date);
      }).toList(),
    );
  }

  Widget _buildHoursForDate(DateTime date) {
    final chosen = _controller.getSelectedHours(date);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(13),
          child: Text(
            'Pilih jam (${_formatDate(date)})',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),

        const Divider(height: 1),

        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          child: Column(
            children: List.generate(12, (index) {
              final hour = 7 + index;
              final unavailable = _isHourUnavailable(date, hour);

              return SizedBox(
                height: 29,
                child: Row(
                  children: [
                    SizedBox(
                      width: 27,
                      height: 27,
                      child: Checkbox(
                        value: chosen.contains(hour),
                        onChanged: unavailable
                            ? null
                            : (_) => _toggleHour(date, hour),
                        activeColor: blue,
                        side: const BorderSide(color: Colors.black54),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),

                    const SizedBox(width: 5),

                    Expanded(
                      child: InkWell(
                        onTap: unavailable
                            ? null
                            : () => _toggleHour(date, hour),
                        child: Text(
                          _formatHour(hour),
                          style: TextStyle(
                            fontSize: 11,
                            color: unavailable
                                ? Colors.grey.shade400
                                : Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),

        const Divider(height: 1),
      ],
    );
  }

  // ========================================
  // TOMBOL BAWAH
  // ========================================

  Widget _buildBottomButtons() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(child: _actionButton('Batal', Colors.red, _handleCancel)),

          const SizedBox(width: 12),

          Expanded(
            child: _actionButton(
              'Keranjang',
              const Color(0xFFFFD328),
              _step == 1 && _hasCompleteHours ? _addToCart : null,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: _actionButton(
              'Lanjut',
              green,
              _step == 0
                  ? (_hasDates ? _continueToHours : null)
                  : (_hasCompleteHours ? _openBookingForm : null),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(String title, Color color, VoidCallback? onPressed) {
    return SizedBox(
      height: 34,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: color,
          foregroundColor: title == 'Keranjang' ? Colors.black : Colors.white,
          disabledBackgroundColor: const Color(0xFFCCCCCC),
          disabledForegroundColor: const Color(0xFF888888),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        ),
        child: Text(
          title,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
