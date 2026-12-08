import 'package:fe_mobile/features/notification/models/notification_model.dart';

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
