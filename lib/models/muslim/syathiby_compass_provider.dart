import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_compass/flutter_compass.dart';
import 'package:muslim_core/muslim_core.dart';

class SyathibyCompassProvider extends MuslimCompassProvider {
  const SyathibyCompassProvider();

  @override
  Stream<double> headingStream() {
    if (kIsWeb) {
      return Stream<double>.error(
        const MuslimCoreException(
          'Browser tidak punya sensor kompas, arah kiblat tidak bisa dihitung',
        ),
      );
    }
    final events = FlutterCompass.events;
    if (events == null) {
      return Stream<double>.error(
        const MuslimCoreException(
          'Sensor kompas tidak tersedia di perangkat ini',
        ),
      );
    }
    return events.map((event) => event.heading ?? 0);
  }
}
