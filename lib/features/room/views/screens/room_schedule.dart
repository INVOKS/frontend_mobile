import 'package:flutter/material.dart';

import '../../../home/views/widgets/home_app_bar.dart';
import '../../../sidebar/sidebar_navigation.dart';
import '../../../sidebar/viewmodels/sidebar_controller.dart';
import '../../../sidebar/views/widgets/sidebar_overlay.dart';
import '../../models/room.dart';
import '../../viewmodels/room_controller.dart';
import 'room_booking_form.dart';

class RoomScheduleScreen extends StatefulWidget {
  const RoomScheduleScreen({
    super.key,
    required this.room,
    this.controller,
  });

  final Room room;
  final RoomScheduleController? controller;

  @override
  State<RoomScheduleScreen> createState() => _RoomScheduleScreenState();
}

class _RoomScheduleScreenState extends State<RoomScheduleScreen> {
  final SidebarController _sidebarController = SidebarController();
  late final RoomScheduleController _scheduleController;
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
  // 0 = pilih tanggal, 1 = pilih jam
  int _step = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _sidebarController.selectMenu(1);

    _ownsController = widget.controller == null;
    _scheduleController = widget.controller ?? RoomScheduleController();
    _scheduleController.addListener(_onScheduleChanged);
    _scheduleController.loadMonth(widget.room.numericId, _visibleMonth);
  }

  void _onScheduleChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _scheduleController.removeListener(_onScheduleChanged);
    if (_ownsController) {
      _scheduleController.dispose();
    }
    _sidebarController.dispose();
    super.dispose();
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void _changeMonth(int offset) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + offset);
    final current = DateTime(_today.year, _today.month);
    if (!_scheduleController.canNavigateToMonth(next, current)) return;

    setState(() {
      _visibleMonth = next;
    });
    _scheduleController.loadMonth(widget.room.numericId, next);
  }

  Future<void> _continueToHours() async {
    if (!_scheduleController.hasDates || !_scheduleController.bookable) return;
    setState(() {
      _step = 1;
    });
    await _scheduleController.loadSelectedDatesAvailability(
      widget.room.numericId,
    );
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
    if (!_scheduleController.hasCompleteHours || !_scheduleController.bookable) {
      return;
    }

    final shouldRefresh = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RoomBookingFormScreen(
          room: widget.room,
          selectedSchedule: _scheduleController.buildScheduleMap(),
          slotStrings: _scheduleController.buildSlotStrings(),
        ),
      ),
    );

    if (shouldRefresh == true && mounted) {
      await _scheduleController.refreshAll(
        widget.room.numericId,
        _visibleMonth,
      );
    }
  }

  void _handleMenuSelected(int index) {
    SidebarNavigation.navigate(
      context: context,
      controller: _sidebarController,
      index: index,
      currentIndex: 1,
    );
  }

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
          if (!_scheduleController.bookable)
            Container(
              width: double.infinity,
              color: Colors.red.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text(
                'Ruangan ini sedang dalam pemeliharaan atau tidak aktif sehingga tidak dapat dipinjam.',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.red.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (_scheduleController.errorMessage != null)
            Container(
              width: double.infinity,
              color: Colors.orange.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _scheduleController.errorMessage!,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.orange.shade900,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _scheduleController.refreshAll(
                      widget.room.numericId,
                      _visibleMonth,
                    ),
                    child: const Text('Coba lagi', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
          if (_step == 0) _buildDateStep() else _buildTimeStep(),
          const Divider(height: 1),
          _buildBottomButtons(),
        ],
      ),
    );
  }

  Widget _buildDateStep() {
    final selectedDates = _scheduleController.selectedDates;

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(13),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Pilih tanggal (maks. 50 slot total)',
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
          child: _scheduleController.isLoadingMonth
              ? const SizedBox(
                  height: 220,
                  child: Center(child: CircularProgressIndicator()),
                )
              : _buildCalendar(),
        ),
        const Divider(height: 1, thickness: 1, color: Color(0xFFD9D9D9)),
        Container(
          width: double.infinity,
          height: 32,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            selectedDates.isNotEmpty
                ? 'Dipilih: ${selectedDates.map(_formatDate).join(', ')}'
                : 'Silakan pilih tanggal terlebih dahulu',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
    final canGoNext =
        _scheduleController.canNavigateToMonth(nextMonth, currentMonth);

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
                '${monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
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
    final selected = _scheduleController.selectedDates
        .any((d) => formatDateKey(d) == key);
    final dayInfo = _scheduleController.getMonthDay(date);
    final selectable = _scheduleController.isDateSelectable(date);

    Color background = Colors.white;
    Color foreground = Colors.black87;

    if (dayInfo == null || dayInfo.status == RoomMonthDayStatus.past) {
      background = Colors.grey.shade200;
      foreground = Colors.grey.shade500;
    } else if (dayInfo.status == RoomMonthDayStatus.full) {
      background = red;
      foreground = Colors.white;
    } else if (selected) {
      background = blue;
      foreground = Colors.white;
    } else if (dayInfo.status == RoomMonthDayStatus.limited) {
      background = yellow;
      foreground = Colors.black87;
    } else {
      // open
      background = Colors.white;
      foreground = Colors.black87;
    }

    return InkWell(
      onTap: selectable ? () => _scheduleController.toggleDate(date) : null,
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
            border: Border.all(color: Colors.black, width: 1),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.black),
        ),
      ],
    );
  }

  Widget _buildTimeStep() {
    if (_scheduleController.isLoadingDay) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      children: _scheduleController.selectedDates
          .map(_buildHoursForDate)
          .toList(),
    );
  }

  Widget _buildHoursForDate(DateTime date) {
    final chosen = _scheduleController.getSelectedHours(date);
    final slots = _scheduleController.getDaySlots(date);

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
          child: slots.isEmpty
              ? const Text(
                  'Data slot tidak tersedia.',
                  style: TextStyle(fontSize: 11, color: Colors.black54),
                )
              : Column(
                  children: slots.map((slot) {
                    final hour = slot.hour;
                    final unavailable =
                        !slot.isAvailable || !_scheduleController.bookable;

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
                                  : (_) => _onToggleHour(date, hour),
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
                                  : () => _onToggleHour(date, hour),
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
                  }).toList(),
                ),
        ),
        const Divider(height: 1),
      ],
    );
  }

  void _onToggleHour(DateTime date, int hour) {
    final err = _scheduleController.toggleHour(date, hour);
    if (err != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Widget _buildBottomButtons() {
    final canContinue = _step == 0
        ? (_scheduleController.hasDates && _scheduleController.bookable)
        : (_scheduleController.hasCompleteHours &&
            _scheduleController.bookable);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: _actionButton('Batal', Colors.red, _handleCancel),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _actionButton(
              'Lanjut',
              green,
              canContinue
                  ? (_step == 0 ? _continueToHours : _openBookingForm)
                  : null,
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
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
