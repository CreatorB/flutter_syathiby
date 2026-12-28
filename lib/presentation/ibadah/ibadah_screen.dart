import 'package:flutter/material.dart';
import 'package:muslim_core/muslim_core.dart';

class IbadahScreen extends StatelessWidget {
  const IbadahScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final entries = MuslimCoreScope.of(context).entries;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ibadah'),
      ),
      body: entries.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Menu ibadah belum tersedia.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : const SingleChildScrollView(
              child: MuslimCoreMenu(),
            ),
    );
  }
}
