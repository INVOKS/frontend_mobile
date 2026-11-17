class InvoksNotification {
  const InvoksNotification({
    required this.id,
    required this.title,
    required this.message,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String message;
  final bool isRead;

  InvoksNotification copyWith({bool? isRead}) {
    return InvoksNotification(
      id: id,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
    );
  }
}

const List<InvoksNotification> notificationDummy = [
  InvoksNotification(
    id: 'notif_1',
    title: 'Penyesuaian Jumlah Peminjaman',
    message:
        'Jumlah Sound yang Anda pinjam pada tanggal '
        '17/10/2026 diubah oleh Admin dari 2 unit menjadi 1 unit.',
  ),
  InvoksNotification(
    id: 'notif_2',
    title: 'Pengingat Jadwal Peminjaman Barang',
    message:
        'Peminjaman Anda terdaftar untuk besok, 25/10/2026. '
        'Harap tunjukkan bukti peminjaman kepada petugas '
        'gudang saat pengambilan barang.',
  ),
];
