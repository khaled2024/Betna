import 'package:flutter/material.dart';

/// `ColoringStudioScreen` links here. Saved colorings restore per story on reopen.
class ColoringGalleryScreen extends StatelessWidget {
  const ColoringGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('رسوماتي')), body: const Center(child: Text('افتح القصة تاني ورسمك محفوظ')));
  }
}
