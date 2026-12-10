import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../settings/logic/app_language_provider.dart';
import 'coloring_engine.dart';
import 'coloring_models.dart';
import 'coloring_store.dart';

/// Saved colorings: last edit and named versions, newest first.
class ColoringGalleryScreen extends StatefulWidget {
  const ColoringGalleryScreen({super.key});

  @override
  State<ColoringGalleryScreen> createState() => _ColoringGalleryScreenState();
}

class _ColoringGalleryScreenState extends State<ColoringGalleryScreen> {
  late List<ColoringEntry> _entries = ColoringStore.listEntries();

  void _reload() => setState(() => _entries = ColoringStore.listEntries());

  Future<void> _delete(ColoringEntry entry) async {
    final copy = currentAppCopy();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(copy.g('تمسحي التلوين؟', 'تمسح التلوين؟', 'Delete this coloring?')),
        content: Text(entry.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(copy.g('لا', 'لا', 'No')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(copy.g('امسحي', 'امسح', 'Delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ColoringStore.deleteEntry(entry.key);
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: Column(
        children: [
          ScreenHeader(
            title: copy.g('تلويناتي', 'تلويناتي', 'My colorings'),
            subtitle: copy.g(
              'اللي اتحفظ من القصص',
              'اللي اتحفظ من القصص',
              'Saved from the stories',
            ),
          ),
          Expanded(
            child: _entries.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        copy.g(
                          'لسه مفيش تلوين محفوظ',
                          'لسه مفيش تلوين محفوظ',
                          'Nothing saved yet',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      MediaQuery.paddingOf(context).bottom + 16,
                    ),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.78,
                    ),
                    itemCount: _entries.length,
                    itemBuilder: (context, index) {
                      final entry = _entries[index];
                      final art = entry.lastEdit ??
                          (entry.versions.isEmpty ? null : entry.versions.last.art);
                      return _GalleryCard(
                        entry: entry,
                        art: art,
                        onDelete: () => _delete(entry),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _GalleryCard extends StatelessWidget {
  const _GalleryCard({
    required this.entry,
    required this.art,
    required this.onDelete,
  });

  final ColoringEntry entry;
  final ColoringArt? art;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final when = DateTime.fromMillisecondsSinceEpoch(entry.updatedAt);
    final date = '${when.day}/${when.month}';
    return Container(
      decoration: BoxDecoration(
        color: cardColorOf(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: hairlineOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
              child: ColoredBox(
                color: Colors.white,
                child: art == null ? const SizedBox.expand() : _ArtThumb(art: art!),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: inkOf(context),
                        ),
                      ),
                      Text(
                        entry.versions.isEmpty ? date : '$date · ${entry.versions.length}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(AppIcons.trash, color: foodColor, size: 20),
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArtThumb extends StatefulWidget {
  const _ArtThumb({required this.art});

  final ColoringArt art;

  @override
  State<_ArtThumb> createState() => _ArtThumbState();
}

class _ArtThumbState extends State<_ArtThumb> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _decode() async {
    final art = widget.art;
    if (art.width <= 0 || art.height <= 0 || art.paint.length != art.width * art.height) {
      return;
    }
    const maxSide = 160;
    final step = (art.width / maxSide).ceil().clamp(1, 32);
    final w = (art.width / step).ceil();
    final h = (art.height / step).ceil();
    final bytes = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final sx = (x * step).clamp(0, art.width - 1);
        final sy = (y * step).clamp(0, art.height - 1);
        final argb = art.paint[sy * art.width + sx];
        final o = (y * w + x) * 4;
        if (argb == 0) {
          bytes[o] = 255;
          bytes[o + 1] = 255;
          bytes[o + 2] = 255;
          bytes[o + 3] = 255;
        } else {
          bytes[o] = (argb >> 16) & 0xFF;
          bytes[o + 1] = (argb >> 8) & 0xFF;
          bytes[o + 2] = argb & 0xFF;
          bytes[o + 3] = 255;
        }
      }
    }
    final image = await rgbaImage(bytes, w, h);
    if (!mounted) {
      image.dispose();
      return;
    }
    setState(() => _image = image);
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return const SizedBox.expand();
    return RawImage(image: image, fit: BoxFit.cover);
  }
}
