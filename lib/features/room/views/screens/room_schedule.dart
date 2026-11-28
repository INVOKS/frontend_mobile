
import 'package:flutter/material.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../../sidebar/sidebar_navigation.dart';

import '../../models/room.dart';
import 'room_booking_form.dart';

class RoomScheduleScreen extends StatefulWidget {
  const RoomScheduleScreen({
    super.key,
    required this.room,
  });

  final Room room;

  @override
  State<RoomScheduleScreen> createState() => _RoomScheduleScreenState();
}

class _RoomScheduleScreenState extends State<RoomScheduleScreen> {
  final SidebarController _sidebarController = SidebarController();

  static const Color blue = Color(0xFF005B96);
  static const Color yellow = Color(0xFFFFF2A0);
  static const Color red = Color(0xFFE72919);
  static const Color green = Color(0xFF00B528);

  static const List<String> monthNames = [
    'Januari', 'Februari', 'Maret', 'April',
    'Mei', 'Juni', 'Juli', 'Agustus',
    'September', 'Oktober', 'November', 'Desember',
  ];

  static const List<String> dayNames = [
    'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min',
  ];

  late DateTime _visibleMonth;

  // 0 = pilih tanggal, 1 = pilih jam
  int _step = 0;

  final List<DateTime> _selectedDates = [];

  final Map<DateTime, Set<int>> _selectedHours = {};

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);

    _sidebarController.selectMenu(1);
  }

  @override
  void dispose() {
    _sidebarController.dispose();
    super.dispose();
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _hasDates => _selectedDates.isNotEmpty;

  bool get _hasCompleteHours {
    if (_selectedDates.isEmpty) return false;

    return _selectedDates.every(
      (date) => _selectedHours[date]?.isNotEmpty ?? false,
    );
  }

  // ========================================
  // DATA DUMMY KETERSEDIAAN
  // ========================================

  bool _isFullyBooked(DateTime date) {
    return date.day % 11 == 0;
  }

  bool _isHourBooked(DateTime date, int hour) {
    if (_isFullyBooked(date)) return true;

    if (date.day % 4 == 0 && hour < 12) {
      return true;
    }

    if (date.day % 5 == 0 && hour >= 16) {
      return true;
    }

    return false;
  }

  bool _isHourUnavailable(DateTime date, int hour) {
    if (_isHourBooked(date, hour)) return true;

    final start = DateTime(
      date.year,
      date.month,
      date.day,
      hour,
    );

    return !start.isAfter(DateTime.now());
  }

  bool _isDateUnavailable(DateTime date) {
    if (date.isBefore(_today)) return true;
    if (_isFullyBooked(date)) return true;

    for (int hour = 7; hour < 19; hour++) {
      if (!_isHourUnavailable(date, hour)) {
        return false;
      }
    }

    return true;
  }

  // ========================================
  // PEMILIHAN TANGGAL
  // ========================================

  void _changeMonth(int offset) {
    final next = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + offset,
    );

    final current = DateTime(_today.year, _today.month);

    if (next.isBefore(current)) return;

    setState(() {
      _visibleMonth = next;
    });
  }

  void _toggleDate(DateTime date) {
    if (_isDateUnavailable(date)) return;

    setState(() {
      if (_selectedDates.contains(date)) {
        _selectedDates.remove(date);
        _selectedHours.remove(date);
      } else {
        if (_selectedDates.length >= 2) return;

        _selectedDates.add(date);
        _selectedDates.sort();
        _selectedHours[date] = <int>{};
      }
    });
  }

  void _continueToHours() {
    if (!_hasDates) return;

    setState(() {
      _step = 1;
    });
  }

  // ========================================
  // PEMILIHAN JAM
  // ========================================

  void _toggleHour(DateTime date, int hour) {
    if (_isHourUnavailable(date, hour)) return;

    setState(() {
      final selected = _selectedHours.putIfAbsent(
        date,
        () => <int>{},
      );

      if (selected.contains(hour)) {
        selected.remove(hour);
      } else {
        selected.add(hour);
      }
    });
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

  void _openBookingForm() {
    if (!_hasCompleteHours) return;

    final schedule = <DateTime, List<int>>{};

    for (final date in _selectedDates) {
      schedule[date] = _selectedHours[date]!.toList()..sort();
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoomBookingFormScreen(
          room: widget.room,
          selectedSchedule: schedule,
        ),
      ),
    );
  }

  void _handleMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 1,
    );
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
        onSearchPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pencarian belum tersedia.'),
            ),
          );
        },
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildPageTitle(),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: _buildScheduleCard(),
                      ),
                    ),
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

  Widget _buildPageTitle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
      child: Row(
        children: [
          IconButton(
            onPressed: _handleCancel,
            icon: const Icon(Icons.arrow_back),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 32,
              minHeight: 32,
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Jadwal Ruangan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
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
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 13,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.room.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  widget.room.capacityLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          if (_step == 0)
            _buildDateStep()
          else
            _buildTimeStep(),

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
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),

        const Divider(height: 1),

        Padding(
          padding: const EdgeInsets.all(10),
          child: _buildCalendar(),
        ),

        const Divider(
          height: 1,
          thickness: 1,
          color: Color(0xFFD9D9D9),
        ),

        Container(
          width: double.infinity,
          height: 32,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            _hasDates
                ? 'Dipilih: ${_selectedDates.map(_formatDate).join(', ')}'
                : 'Silakan pilih tanggal terlebih dahulu',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.black87,
            ),
          ),
        ),

        const Divider(
          height: 1,
          thickness: 1,
          color: Color(0xFFD9D9D9),
        ),

        _buildLegend(),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildCalendar() {
    final firstDay = DateTime(
      _visibleMonth.year,
      _visibleMonth.month,
      1,
    );

    final daysInMonth = DateUtils.getDaysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );

    final leading = firstDay.weekday - 1;

    final totalCells = ((leading + daysInMonth + 6) ~/ 7) * 7;

    final currentMonth = DateTime(_today.year, _today.month);

    return Column(
      children: [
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
              onPressed: () => _changeMonth(1),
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
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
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
    final selected = _selectedDates.contains(date);
    final unavailable = _isDateUnavailable(date);

    Color background = Colors.white;
    Color foreground = Colors.black87;

    if (unavailable) {
      background = red;
      foreground = Colors.white;
    } else if (selected) {
      background = blue;
      foreground = Colors.white;
    } else if (_hasLimitedHours(date)) {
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
          border: selected
              ? Border.all(color: blue, width: 2)
              : null,
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected
                ? FontWeight.bold
                : FontWeight.normal,
            color: foreground,
          ),
        ),
      ),
    );
  }

  bool _hasLimitedHours(DateTime date) {
    for (int hour = 7; hour < 19; hour++) {
      if (_isHourUnavailable(date, hour)) {
        return true;
      }
    }
    return false;
  }

  Widget _buildLegend() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _legendItem(yellow, 'Tersedia terbatas'),
          const SizedBox(height: 2),
          _legendItem(red, 'Tidak tersedia'),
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
            border: Border.all(
              color: Colors.black,
              width: 1,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.black,
          ),
        ),
      ],
    );
  }

  // ========================================
  // TAHAP 2: JAM PER TANGGAL
  // ========================================

  Widget _buildTimeStep() {
    return Column(
      children: _selectedDates.map((date) {
        return _buildHoursForDate(date);
      }).toList(),
    );
  }

  Widget _buildHoursForDate(DateTime date) {
    final chosen = _selectedHours[date] ?? <int>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(13),
          child: Text(
            'Pilih jam (${_formatDate(date)})',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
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
                        side: const BorderSide(
                          color: Colors.black54,
                        ),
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
          Expanded(
            child: _actionButton(
              'Batal',
              Colors.red,
              _handleCancel,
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

  Widget _actionButton(
    String title,
    Color color,
    VoidCallback? onPressed,
  ) {
    return SizedBox(
      height: 36,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFCCCCCC),
          disabledForegroundColor: const Color(0xFF888888),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
          ),
        ),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
