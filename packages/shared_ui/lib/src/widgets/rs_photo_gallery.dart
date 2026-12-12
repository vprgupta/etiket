import 'package:flutter/material.dart';
import 'package:shared_models/shared_models.dart';
import '../tokens.dart';

class RsPhotoGallery extends StatefulWidget {
  final List<VehiclePhoto> photos;
  final double height;
  final bool showCategoryFilter;
  final bool photosVerified;
  final bool hasSamplePhotos;

  const RsPhotoGallery({
    super.key,
    required this.photos,
    this.height = 220,
    this.showCategoryFilter = true,
    this.photosVerified = false,
    this.hasSamplePhotos = false,
  });

  @override
  State<RsPhotoGallery> createState() => _RsPhotoGalleryState();
}

class _RsPhotoGalleryState extends State<RsPhotoGallery> {
  String _selectedCategory = 'all';

  @override
  Widget build(BuildContext context) {
    final categories = <String>{'all', ...widget.photos.map((p) => p.category)};
    final filtered = _selectedCategory == 'all'
        ? widget.photos
        : widget.photos.where((p) => p.category == _selectedCategory).toList();

    if (widget.photos.isEmpty) {
      return Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: RsColors.navy900,
          borderRadius: BorderRadius.circular(RsRadii.lg),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.directions_bus_filled,
                  size: 48, color: Colors.white54),
              SizedBox(height: 8),
              Text(
                'No interior photographs uploaded yet',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: RsSpacing.sm),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: widget.photosVerified
                ? RsColors.successSoft
                : RsColors.warningSoft,
            borderRadius: BorderRadius.circular(RsRadii.sm),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.photosVerified
                    ? Icons.verified_outlined
                    : Icons.info_outline,
                size: 15,
                color: widget.photosVerified
                    ? RsColors.success
                    : const Color(0xFF916114),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  widget.photosVerified
                      ? 'Verified fleet photographs'
                      : widget.hasSamplePhotos
                          ? 'Sample reference photos — not verified real fleet images'
                          : 'Operator photos pending verification',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: widget.photosVerified
                        ? RsColors.success
                        : const Color(0xFF916114),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.showCategoryFilter && categories.length > 2) ...[
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final cat = categories.elementAt(idx);
                final selected = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(cat[0].toUpperCase() + cat.substring(1)),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              },
            ),
          ),
          const SizedBox(height: RsSpacing.sm),
        ],
        SizedBox(
          height: widget.height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(width: RsSpacing.md),
            itemBuilder: (context, index) {
              final photo = filtered[index];
              return GestureDetector(
                onTap: () => _openLightbox(context, filtered, index),
                child: SizedBox(
                  width: 300,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(RsRadii.lg),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          photo.url,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _CoachFallbackCard(
                            category: photo.category,
                            caption: photo.caption,
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [Colors.black87, Colors.transparent],
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.white24,
                                    borderRadius:
                                        BorderRadius.circular(RsRadii.pill),
                                  ),
                                  child: Text(
                                    photo.category.toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    photo.caption ?? 'Coach view',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.zoom_out_map,
                                    size: 16, color: Colors.white70),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _openLightbox(
      BuildContext context, List<VehiclePhoto> photos, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _PhotoLightboxPage(
          photos: photos,
          initialIndex: initialIndex,
        ),
      ),
    );
  }
}

class _CoachFallbackCard extends StatelessWidget {
  final String category;
  final String? caption;

  const _CoachFallbackCard({required this.category, this.caption});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [RsColors.navy900, RsColors.navy800],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.airline_seat_recline_extra,
                size: 42, color: RsColors.sky),
            const SizedBox(height: 8),
            Text(
              caption ?? '${category.toUpperCase()} VIEW',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoLightboxPage extends StatefulWidget {
  final List<VehiclePhoto> photos;
  final int initialIndex;

  const _PhotoLightboxPage({
    required this.photos,
    required this.initialIndex,
  });

  @override
  State<_PhotoLightboxPage> createState() => _PhotoLightboxPageState();
}

class _PhotoLightboxPageState extends State<_PhotoLightboxPage> {
  late final PageController _controller;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.photos[_currentIndex];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${_currentIndex + 1} / ${widget.photos.length} • ${current.category.toUpperCase()}',
          style: const TextStyle(color: Colors.white, fontSize: 15),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.photos.length,
              onPageChanged: (idx) => setState(() => _currentIndex = idx),
              itemBuilder: (_, idx) {
                final photo = widget.photos[idx];
                return InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Center(
                    child: Image.network(
                      photo.url,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => _CoachFallbackCard(
                        category: photo.category,
                        caption: photo.caption,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (current.caption != null)
            Padding(
              padding: const EdgeInsets.all(RsSpacing.lg),
              child: Text(
                current.caption!,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}
