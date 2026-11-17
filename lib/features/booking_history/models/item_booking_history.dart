import 'booking_history.dart';

/// Satu jenis/unit barang yang tercatat dalam transaksi peminjaman.
class ItemBookingDetail {
  const ItemBookingDetail({
    required this.name,
    required this.unitCode,
    required this.imagePath,
    this.quantity = 1,
  });

  final String name;
  final String unitCode;
  final String imagePath;
  final int quantity;
}

/// Data riwayat peminjaman barang, terpisah dari keranjang yang belum dipinjam.
class ItemBookingHistory {
  const ItemBookingHistory({
    required this.bookingId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.items,
  });

  final String bookingId;
  final DateTime date;
  final String startTime;
  final String endTime;
  final BookingStatus status;
  final List<ItemBookingDetail> items;
}
