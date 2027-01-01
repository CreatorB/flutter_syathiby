import 'package:flutter/material.dart';
import 'package:syathiby/presentation/ibadah/ibadah_screen.dart';

/// Guest prayer screen with routes that are safe for unauthenticated users.
class GuestPrayerScreen extends StatelessWidget {
  const GuestPrayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const IbadahScreen();
  }
}
