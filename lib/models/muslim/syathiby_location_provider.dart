import 'package:geolocator/geolocator.dart';
import 'package:muslim_core/muslim_core.dart';

class SyathibyLocationProvider extends MuslimLocationProvider {
  const SyathibyLocationProvider(this.readPosition);

  final Future<Position> Function() readPosition;

  @override
  Future<MuslimCoordinates> current() async {
    try {
      final position = await readPosition();
      return MuslimCoordinates(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on MuslimCoreException {
      rethrow;
    } catch (error) {
      throw MuslimCoreException(_pesanLokasi(error));
    }
  }

  String _pesanLokasi(Object error) {
    final text = error.toString().trim();
    final lower = text.toLowerCase();
    if (lower.contains('gps mati') || lower.contains('service disabled')) {
      return 'Layanan lokasi tidak aktif, nyalakan lokasi perangkat';
    }
    if (lower.contains('ditolak secara permanen') ||
        lower.contains('permanently denied')) {
      return 'Izin lokasi ditolak permanen, buka dari pengaturan perangkat';
    }
    if (text.isEmpty) {
      return 'Lokasi perangkat tidak bisa dibaca';
    }
    return text;
  }
}
