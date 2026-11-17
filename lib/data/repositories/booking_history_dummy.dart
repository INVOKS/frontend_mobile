
import '../../features/booking_history/models/booking_history.dart';

// =======================================
// DUMMY DATA RIWAYAT PEMINJAMAN RUANGAN
// =======================================
//
// Status booking mengikuti desain Figma:
// upcoming  = Mendatang (header kuning)
// completed = Selesai (header abu-abu)
//
// Data ini hanya untuk keperluan pengujian UI.

final List<BookingHistory> roomBookingHistoryDummy = [
  // =====================================
  // BOOKING #001 - MENDATANG
  // =====================================
  BookingHistory(
    bookingId: '#001',
    startDate: DateTime(2026, 10, 15),
    endDate: DateTime(2026, 10, 22),
    startTime: '13.00',
    endTime: '17.00',
    building: 'BNI',
    room: 'B02',
    floor: 'Basement',
    capacity: 30,
    activityName: 'Seminar AI Beyond Limits',
    status: BookingStatus.upcoming,
  ),

  // =====================================
  // BOOKING #002 - SELESAI
  // =====================================
  BookingHistory(
    bookingId: '#002',
    startDate: DateTime(2026, 10, 15),
    endDate: DateTime(2026, 10, 15),
    startTime: '13.00',
    endTime: '19.00',
    building: 'BNI',
    room: '204',
    floor: '2',
    capacity: 80,
    activityName: 'Rapat TI Charity',
    status: BookingStatus.completed,
  ),

  // =====================================
  // BOOKING #003 - MENDATANG
  // =====================================
  BookingHistory(
    bookingId: '#003',
    startDate: DateTime(2026, 10, 20),
    endDate: DateTime(2026, 10, 20),
    startTime: '07.00',
    endTime: '14.00',
    building: 'Dieng',
    room: '502',
    floor: '5',
    capacity: 60,
    activityName: 'Technical meeting',
    status: BookingStatus.upcoming,
  ),

  // =====================================
  // BOOKING #004 - SELESAI
  // =====================================
  BookingHistory(
    bookingId: '#004',
    startDate: DateTime(2026, 10, 16),
    endDate: DateTime(2026, 10, 16),
    startTime: '13.00',
    endTime: '16.00',
    building: 'Kp',
    room: '304',
    floor: '3',
    capacity: 45,
    activityName: 'Kelas pengganti',
    status: BookingStatus.completed,
  ),
];
