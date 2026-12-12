import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/widgets/ui.dart';

/// Photos are stored as small "data:" URLs inside the saved app data, so they
/// survive restarts without a server. They're shrunk when picked to keep the
/// saved data small (browsers only allow a few MB).
// Backend needed: upload photos to storage and keep only their URLs.

const _maxSide = 900.0;
const _quality = 70;
const _maxDataUriLength = 900 * 1024; // ~650 KB of image after encoding

/// Lets the user pick a photo from their gallery / files.
/// Returns a data URL, or null if they cancelled or it failed.
Future<String?> pickPhoto(BuildContext context, {ImageSource source = ImageSource.gallery}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: _maxSide,
      maxHeight: _maxSide,
      imageQuality: _quality,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final name = file.name.toLowerCase();
    final mime = file.mimeType ??
        (name.endsWith('.png')
            ? 'image/png'
            : name.endsWith('.webp')
                ? 'image/webp'
                : name.endsWith('.gif')
                    ? 'image/gif'
                    : 'image/jpeg');
    final uri = 'data:$mime;base64,${base64Encode(bytes)}';
    if (uri.length > _maxDataUriLength) {
      messenger.showSnackBar(
        const SnackBar(content: Text('That photo is too big to save. Try a smaller one or a screenshot of it.')),
      );
      return null;
    }
    return uri;
  } catch (e) {
    messenger.showSnackBar(const SnackBar(content: Text("Couldn't open that photo. Try another one.")));
    return null;
  }
}

final Map<int, Uint8List> _decoded = {};

Uint8List? _bytesFor(String url) {
  if (!url.startsWith('data:')) return null;
  return _decoded.putIfAbsent(url.hashCode, () {
    try {
      return UriData.parse(url).contentAsBytes();
    } catch (_) {
      return Uint8List(0);
    }
  });
}

/// A recipe photo if there is one, otherwise the coloured placeholder.
class RecipePhoto extends StatelessWidget {
  final String? url;
  final String seed; // picks the placeholder colour
  final double height;
  final double radius;
  final double iconSize;
  final Widget? badge;

  const RecipePhoto({
    super.key,
    required this.url,
    required this.seed,
    this.height = 180,
    this.radius = 16,
    this.iconSize = 56,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = FoodArt(seed: seed, height: height, radius: radius, iconSize: iconSize, badge: badge);
    final u = url;
    if (u == null || u.isEmpty) return placeholder;

    Widget? image;
    final bytes = _bytesFor(u);
    if (bytes != null) {
      if (bytes.isEmpty) return placeholder;
      image = Image.memory(
        bytes,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else if (u.startsWith('http')) {
      image = Image.network(
        u,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
        loadingBuilder: (context, child, progress) => progress == null ? child : placeholder,
      );
    }
    if (image == null) return placeholder;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: AppColors.stone),
            image,
            if (badge != null) Positioned(top: 12, left: 12, child: badge!),
          ],
        ),
      ),
    );
  }
}

/// Round profile picture, falling back to initials.
class ProfilePhoto extends StatelessWidget {
  final String name;
  final String? url;
  final double size;
  final bool dark;

  const ProfilePhoto({super.key, required this.name, required this.url, this.size = 40, this.dark = false});

  @override
  Widget build(BuildContext context) {
    final u = url;
    final bytes = u == null ? null : _bytesFor(u);
    if (bytes == null || bytes.isEmpty) return Avatar(name: name, size: size, dark: dark);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
        image: DecorationImage(image: MemoryImage(bytes), fit: BoxFit.cover),
      ),
    );
  }
}
