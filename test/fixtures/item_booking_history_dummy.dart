import 'package:fe_mobile/features/booking_history/models/booking_history.dart';
import 'package:fe_mobile/features/booking_history/models/item_booking_history.dart';

final List<ItemBookingHistory> itemBookingHistoryDummy = [
  ItemBookingHistory(
    bookingId: '#001',
    date: DateTime(2026, 10, 14),
    startTime: '09.00',
    endTime: '18.00',
    status: BookingStatus.upcoming,
    items: const [
      ItemBookingDetail(name: 'Sofa Vokasi', unitCode: 'SF_01', imagePath: ''),
      ItemBookingDetail(name: 'Proyektor', unitCode: 'PK_01', imagePath: ''),
      ItemBookingDetail(name: 'Proyektor', unitCode: 'PK_02', imagePath: ''),
    ],
  ),
  ItemBookingHistory(
    bookingId: '#002',
    date: DateTime(2026, 10, 10),
    startTime: '09.00',
    endTime: '18.00',
    status: BookingStatus.completed,
    items: const [
      ItemBookingDetail(name: 'Sofa Vokasi', unitCode: 'SF_01', imagePath: ''),
      ItemBookingDetail(name: 'Proyektor', unitCode: 'PK_01', imagePath: ''),
    ],
  ),
  ItemBookingHistory(
    bookingId: '#003',
    date: DateTime(2026, 10, 21),
    startTime: '09.00',
    endTime: '18.00',
    status: BookingStatus.upcoming,
    items: const [
      ItemBookingDetail(name: 'Sofa Vokasi', unitCode: 'SF_01', imagePath: ''),
      ItemBookingDetail(name: 'Proyektor', unitCode: 'PK_01', imagePath: ''),
      ItemBookingDetail(name: 'Proyektor', unitCode: 'PK_02', imagePath: ''),
      ItemBookingDetail(name: 'Sofa Vokasi', unitCode: 'SF_02', imagePath: ''),
    ],
  ),
  ItemBookingHistory(
    bookingId: '#004',
    date: DateTime(2026, 10, 11),
    startTime: '12.00',
    endTime: '15.00',
    status: BookingStatus.completed,
    items: const [
      ItemBookingDetail(name: 'Sofa Vokasi', unitCode: 'SF_01', imagePath: ''),
      ItemBookingDetail(name: 'Proyektor', unitCode: 'PK_01', imagePath: ''),
    ],
  ),
  ItemBookingHistory(
    bookingId: '#005',
    date: DateTime(2026, 10, 16),
    startTime: '07.00',
    endTime: '18.00',
    status: BookingStatus.upcoming,
    items: const [
      ItemBookingDetail(name: 'Sofa Vokasi', unitCode: 'SF_01', imagePath: ''),
    ],
  ),
];
