import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:rajasthani_ras/app/app_theme.dart';
import 'package:rajasthani_ras/core/cache/theme_image_cache_manager.dart';
import 'package:rajasthani_ras/features/idioms/domain/idiom.dart';
import 'package:rajasthani_ras/features/themes/domain/idiom_theme.dart';
import 'package:rajasthani_ras/features/themes/domain/theme_repository.dart';
import 'package:rajasthani_ras/features/themes/presentation/services/share_image_renderer.dart';
import 'package:rajasthani_ras/features/themes/presentation/services/whatsapp_share_service.dart';
import 'package:path_provider/path_provider.dart';

class SharePreviewPage extends StatefulWidget {
  const SharePreviewPage({
    required this.idiom,
    required this.themeRepository,
    this.shareService = const WhatsAppShareService(),
    super.key,
  });

  final Idiom idiom;
  final ThemeRepository themeRepository;
  final WhatsAppShareService shareService;

  @override
  State<SharePreviewPage> createState() => _SharePreviewPageState();
}

class _SharePreviewPageState extends State<SharePreviewPage> {
  final _previewKey = GlobalKey();
  late final Future<List<IdiomTheme>> _themesFuture;
  String? _selectedThemeId;
  bool _imageLoaded = false;
  bool _imageFailed = false;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _themesFuture = widget.themeRepository.getActiveThemes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview your share')),
      body: FutureBuilder<List<IdiomTheme>>(
        future: _themesFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _PreviewMessage(
              icon: Icons.cloud_off_rounded,
              title: 'Themes could not be loaded',
              message: snapshot.error.toString(),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final allThemes = snapshot.data!;
          if (allThemes.isEmpty) {
            return const _PreviewMessage(
              icon: Icons.wallpaper_outlined,
              title: 'No themes available',
              message: 'Please try again when a theme has been added.',
            );
          }

          final categoryId = _normalizeCategory(widget.idiom.categoryId);
          final categoryThemes = allThemes
              .where((theme) => _normalizeCategory(theme.name) == categoryId)
              .toList(growable: false);
          final hasCategoryThemes = categoryThemes.isNotEmpty;
          final themes = hasCategoryThemes ? categoryThemes : allThemes;
          final selectedTheme = themes.firstWhere(
            (theme) => theme.id == _selectedThemeId,
            orElse: () => themes.first,
          );
          return _buildPreview(
            context,
            themes,
            selectedTheme,
            showCategoryFallback: !hasCategoryThemes,
          );
        },
      ),
    );
  }

  Widget _buildPreview(
    BuildContext context,
    List<IdiomTheme> themes,
    IdiomTheme selectedTheme, {
    required bool showCategoryFallback,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final previewWidth = constraints.maxWidth < 390
            ? constraints.maxWidth - 40
            : 350.0;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Center(
              child: SizedBox(
                width: previewWidth,
                height: previewWidth,
                child: RepaintBoundary(
                  key: _previewKey,
                  child: _ShareArtwork(
                    idiom: widget.idiom,
                    theme: selectedTheme,
                    onImageLoaded: _markImageLoaded,
                    onImageFailed: _markImageFailed,
                  ),
                ),
              ),
            ),
            if (_imageFailed) ...[
              const SizedBox(height: 10),
              const Text(
                'This theme image could not be loaded. Choose another theme to continue.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.maroon),
              ),
            ],
            const SizedBox(height: 22),
            const Text(
              'CHOOSE A BACKGROUND',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
            if (showCategoryFallback) ...[
              const SizedBox(height: 6),
              const Text(
                'No category-specific backgrounds found. Showing all available backgrounds.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: themes.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final theme = themes[index];
                  final selected = theme.id == selectedTheme.id;
                  return _ThemeOption(
                    theme: theme,
                    selected: selected,
                    onTap: () {
                      setState(() {
                        _selectedThemeId = theme.id;
                        _imageLoaded = false;
                        _imageFailed = false;
                      });
                    },
                  );
                },
              ),
            ),
            if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _imageLoaded && !_isSharing ? _shareImage : null,
                icon: _isSharing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded),
                label: Text(
                  _isSharing ? 'Preparing image…' : 'Share to WhatsApp',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              if (!_imageLoaded && !_imageFailed)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'Preparing the background image…',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }

  void _markImageLoaded() {
    if (mounted && !_imageLoaded) {
      setState(() {
        _imageLoaded = true;
        _imageFailed = false;
      });
    }
  }

  void _markImageFailed() {
    if (mounted && !_imageFailed) {
      setState(() {
        _imageFailed = true;
        _imageLoaded = false;
      });
    }
  }

  Future<void> _shareImage() async {
    setState(() => _isSharing = true);
    File? exportFile;
    try {
      final renderObject = _previewKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw StateError('The share preview is not ready to export.');
      }

      final bytes = await renderSharePng(renderObject);
      final tempDirectory = await getTemporaryDirectory();
      final shareDirectory = Directory(
        '${tempDirectory.path}${Platform.pathSeparator}share_images',
      );
      await shareDirectory.create(recursive: true);
      await _removeExpiredExports(shareDirectory);
      exportFile = File(
        '${shareDirectory.path}${Platform.pathSeparator}'
        'share-${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await exportFile.writeAsBytes(bytes, flush: true);
      await widget.shareService.shareImage(exportFile.path);
    } on PlatformException catch (error) {
      if (mounted) {
        final message = error.code == 'whatsapp_not_installed'
            ? 'WhatsApp is not installed. Install WhatsApp to share this image.'
            : 'Sharing failed: ${error.message ?? error.code}';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } on StateError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Sharing failed: $error')));
      }
    } finally {
      if (exportFile != null) {
        _deleteExportWhenSafe(exportFile);
      }
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  void _deleteExportWhenSafe(File file) {
    unawaited(_deleteAfterDelay(file));
  }

  Future<void> _deleteAfterDelay(File file) async {
    await Future<void>.delayed(const Duration(minutes: 10));
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      return;
    }
  }

  Future<void> _removeExpiredExports(Directory directory) async {
    final expiration = DateTime.now().subtract(const Duration(days: 1));
    try {
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File ||
            !entity.uri.pathSegments.last.startsWith('share-')) {
          continue;
        }
        try {
          if ((await entity.lastModified()).isBefore(expiration)) {
            await entity.delete();
          }
        } on FileSystemException {
          continue;
        }
      }
    } on FileSystemException {
      return;
    }
  }
}

String _normalizeCategory(String value) {
  return value.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '_');
}

class _ShareArtwork extends StatelessWidget {
  const _ShareArtwork({
    required this.idiom,
    required this.theme,
    required this.onImageLoaded,
    required this.onImageFailed,
  });

  final Idiom idiom;
  final IdiomTheme theme;
  final VoidCallback onImageLoaded;
  final VoidCallback onImageFailed;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: theme.imageUrl,
            cacheManager: kIsWeb ? null : ThemeImageCacheManager.instance,
            fit: BoxFit.cover,
            imageBuilder: (context, imageProvider) {
              return Image(
                image: ResizeImage(
                  imageProvider,
                  width: 512,
                  height: 512,
                  policy: ResizeImagePolicy.fit,
                ),
                fit: BoxFit.cover,
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (wasSynchronouslyLoaded || frame != null) {
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => onImageLoaded(),
                    );
                  }
                  return child;
                },
              );
            },
            placeholder: (context, url) => const ColoredBox(
              color: AppColors.maroon,
              child: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
            errorWidget: (context, url, error) {
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => onImageFailed(),
              );
              return const ColoredBox(
                color: AppColors.maroon,
                child: Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
              );
            },
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x16000000),
                  Color(0x3D000000),
                  Color(0xC4000000),
                ],
                stops: [0, 0.38, 1],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(42),
            child: Column(
              children: [
                const SizedBox(height: 38),
                Image.asset(
                  'assets/images/rajasthani_ras_logo.png',
                  width: 42,
                  height: 22,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: 4),
                const Text(
                  'RAJASTHANI RAS',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const Spacer(),
                Expanded(
                  flex: 3,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: 250,
                        child: Text(
                          idiom.rajasthaniText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            height: 1.45,
                            shadows: [
                              Shadow(blurRadius: 12, color: Colors.black54),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Text(
                  idiom.englishMeaning,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 34),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final IdiomTheme theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 112,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.terracotta : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: theme.imageUrl,
                cacheManager: kIsWeb ? null : ThemeImageCacheManager.instance,
                fit: BoxFit.cover,
                placeholder: (_, _) => const ColoredBox(
                  color: AppColors.border,
                  child: Icon(Icons.image_outlined, color: AppColors.muted),
                ),
                errorWidget: (_, _, _) => const ColoredBox(
                  color: AppColors.border,
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.muted,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  color: Colors.black54,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 4,
                  ),
                  child: Text(
                    theme.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewMessage extends StatelessWidget {
  const _PreviewMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: AppColors.terracotta),
            const SizedBox(height: 14),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
