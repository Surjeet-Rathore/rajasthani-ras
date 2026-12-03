import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:rajasthani_ras/app/app_theme.dart';
import 'package:rajasthani_ras/core/analytics/app_analytics.dart';
import 'package:rajasthani_ras/features/ads/presentation/widgets/banner_ad_slot.dart';
import 'package:rajasthani_ras/features/idioms/domain/idiom.dart';
import 'package:rajasthani_ras/features/idioms/presentation/bloc/idiom_cubit.dart';
import 'package:rajasthani_ras/features/themes/domain/theme_repository.dart';
import 'package:rajasthani_ras/features/themes/presentation/pages/share_preview_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({this.showAds = false, this.analytics, super.key});

  final bool showAds;
  final AppAnalytics? analytics;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return BlocListener<IdiomCubit, IdiomState>(
      listenWhen: (previous, current) =>
          previous.favoriteError != current.favoriteError &&
          current.favoriteError != null,
      listener: (context, state) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.favoriteError!)));
        context.read<IdiomCubit>().clearFavoriteError();
      },
      child: Scaffold(
        body: SafeArea(
          child: _selectedTab == 0
              ? _HomeContent(
                  showAds: widget.showAds,
                  analytics: widget.analytics,
                  onOpenFavorites: () {
                    setState(() => _selectedTab = 1);
                    context.read<IdiomCubit>()
                      ..selectCategory(null)
                      ..setSearchQuery('');
                  },
                )
              : _FavoritesContent(showAds: widget.showAds),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedTab,
          onDestinationSelected: (index) {
            setState(() => _selectedTab = index);
            context.read<IdiomCubit>()
              ..selectCategory(null)
              ..setSearchQuery('');
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(Icons.favorite_rounded),
              label: 'Saved',
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this.showAds,
    required this.onOpenFavorites,
    this.analytics,
  });

  final bool showAds;
  final VoidCallback onOpenFavorites;
  final AppAnalytics? analytics;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<IdiomCubit>();
    return _PageSliverView(
      slivers: [
        SliverToBoxAdapter(
          child: _DashboardHeader(onOpenFavorites: onOpenFavorites),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 22)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              onChanged: cubit.setSearchQuery,
              onSubmitted: (query) {
                final analytics = this.analytics;
                if (analytics != null) {
                  unawaited(analytics.logSearch(query));
                }
              },
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search sayings or meanings',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
        BlocSelector<IdiomCubit, IdiomState, String?>(
          selector: (state) => state.categoryId,
          builder: (context, categoryId) => SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionHeading(
                  eyebrow: 'EXPLORE BY MOOD',
                  title: 'Pick your kind of wisdom',
                ),
                const SizedBox(height: 14),
                _CategoryStrip(
                  selectedId: categoryId,
                  onSelected: (categoryId) {
                    cubit.selectCategory(categoryId);
                    final analytics = this.analytics;
                    if (analytics != null) {
                      unawaited(analytics.logCategorySelected(categoryId));
                    }
                  },
                ),
                const SizedBox(height: 28),
                _SectionHeading(
                  eyebrow: categoryId == null
                      ? 'FROM THE FOLKLORE'
                      : 'CATEGORY',
                  title: categoryId == null
                      ? 'Sayings to keep close'
                      : _categoryTitle(categoryId),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),
        BlocBuilder<IdiomCubit, IdiomState>(
          buildWhen: (previous, current) =>
              previous.idioms != current.idioms ||
              previous.favoriteIds != current.favoriteIds ||
              previous.categoryId != current.categoryId ||
              previous.searchQuery != current.searchQuery ||
              previous.isLoading != current.isLoading ||
              previous.errorMessage != current.errorMessage,
          builder: (context, state) => _ExploreIdiomSliver(
            state: state,
            idioms: state.visibleIdioms(),
            emptyMessage: state.searchQuery.isNotEmpty
                ? 'No sayings match that search yet.'
                : 'No sayings in this category yet.',
          ),
        ),
        if (showAds) const SliverToBoxAdapter(child: BannerAdSlot()),
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }
}

class _FavoritesContent extends StatelessWidget {
  const _FavoritesContent({required this.showAds});

  final bool showAds;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<IdiomCubit, IdiomState>(
      builder: (context, state) {
        return _PageScrollView(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 28, 20, 22),
              child: _SectionHeading(
                eyebrow: 'YOUR PERSONAL COLLECTION',
                title: 'Saved sayings',
              ),
            ),
            _IdiomResults(
              state: state,
              idioms: state.visibleIdioms(favoritesOnly: true),
              emptyMessage: 'Save a saying and it will be waiting here.',
              favoritesOnly: true,
            ),
            if (showAds) const BannerAdSlot(),
          ],
        );
      },
    );
  }
}

class _PageScrollView extends StatelessWidget {
  const _PageScrollView({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(padding: EdgeInsets.zero, children: children),
      ),
    );
  }
}

class _PageSliverView extends StatelessWidget {
  const _PageSliverView({required this.slivers});

  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: CustomScrollView(slivers: slivers),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.onOpenFavorites});

  final VoidCallback onOpenFavorites;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/rajasthani_ras_logo.png',
                  height: 42,
                  width: 42,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'RAJASTHANI RAS',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              IconButton(
                onPressed: onOpenFavorites,
                tooltip: 'Saved sayings',
                icon: const Icon(Icons.bookmark_border_rounded),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.maroon, AppColors.terracotta],
              ),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -9,
                  top: -19,
                  child: Icon(
                    Icons.wb_sunny_outlined,
                    size: 112,
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Padharo सा!',
                      style: Theme.of(
                        context,
                      ).textTheme.headlineMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'A little Rajasthan in every saying.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.86),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _FolkMotif(),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FolkMotif extends StatelessWidget {
  const _FolkMotif();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 7,
      children: [
        for (var index = 0; index < 5; index++)
          Container(
            width: index.isEven ? 8 : 5,
            height: index.isEven ? 8 : 5,
            margin: const EdgeInsets.symmetric(vertical: 5),
            decoration: const BoxDecoration(
              color: AppColors.saffron,
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.eyebrow, required this.title});

  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: const TextStyle(
              color: AppColors.terracotta,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 5),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.selectedId, required this.onSelected});

  final String? selectedId;
  final ValueChanged<String?> onSelected;

  static const _categories = [
    ('funny', 'Funny', Icons.sentiment_very_satisfied_rounded),
    ('daily_chat', 'Daily Chat', Icons.chat_bubble_outline_rounded),
    ('roasting', 'Roasting', Icons.local_fire_department_rounded),
    ('swag', 'Swag', Icons.bolt_rounded),
    ('trending_now', 'Trending Now', Icons.trending_up_rounded),
    ('yaarana', 'Yaarana', Icons.diversity_3_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 43,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        children: [
          _CategoryChip(
            label: 'All',
            icon: Icons.grid_view_rounded,
            selected: selectedId == null,
            onTap: () => onSelected(null),
          ),
          for (final (id, label, icon) in _categories)
            _CategoryChip(
              label: label,
              icon: icon,
              selected: selectedId == id,
              onTap: () => onSelected(id),
            ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar: Icon(icon, size: 16),
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.saffron.withValues(alpha: 0.28),
        side: BorderSide(
          color: selected ? AppColors.saffron : AppColors.border,
        ),
        labelStyle: TextStyle(
          color: selected ? AppColors.maroon : AppColors.ink,
          fontWeight: FontWeight.w600,
        ),
        showCheckmark: false,
      ),
    );
  }
}

class _IdiomResults extends StatelessWidget {
  const _IdiomResults({
    required this.state,
    required this.idioms,
    required this.emptyMessage,
    this.favoritesOnly = false,
  });

  final IdiomState state;
  final List<Idiom> idioms;
  final String emptyMessage;
  final bool favoritesOnly;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(36),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: _MessageCard(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load sayings',
          message: state.errorMessage!,
        ),
      );
    }
    if (idioms.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: _MessageCard(
          icon: favoritesOnly
              ? Icons.bookmark_border_rounded
              : Icons.auto_awesome_outlined,
          title: favoritesOnly ? 'Your collection is waiting' : 'Coming soon',
          message: emptyMessage,
        ),
      );
    }

    return Column(
      children: [
        for (final idiom in idioms)
          _IdiomCard(
            idiom: idiom,
            isFavorite: state.favoriteIds.contains(idiom.id),
          ),
      ],
    );
  }
}

class _ExploreIdiomSliver extends StatelessWidget {
  const _ExploreIdiomSliver({
    required this.state,
    required this.idioms,
    required this.emptyMessage,
  });

  final IdiomState state;
  final List<Idiom> idioms;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(36),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (state.errorMessage != null) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: _MessageCard(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load sayings',
            message: state.errorMessage!,
          ),
        ),
      );
    }
    if (idioms.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: _MessageCard(
            icon: Icons.auto_awesome_outlined,
            title: 'Coming soon',
            message: emptyMessage,
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final idiom = idioms[index];
        return _IdiomCard(
          key: ValueKey(idiom.id),
          idiom: idiom,
          isFavorite: state.favoriteIds.contains(idiom.id),
        );
      }, childCount: idioms.length),
    );
  }
}

class _IdiomCard extends StatelessWidget {
  const _IdiomCard({required this.idiom, required this.isFavorite, super.key});

  final Idiom idiom;
  final bool isFavorite;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.fromLTRB(16, 15, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  idiom.rajasthaniText,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontSize: 18, height: 1.35),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: isFavorite ? 'Remove from saved' : 'Save saying',
                onPressed: () =>
                    context.read<IdiomCubit>().toggleFavorite(idiom),
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFavorite ? AppColors.terracotta : AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(idiom.hindiMeaning, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 2),
          Text(
            idiom.englishMeaning,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          if (idiom.usageContext != null ||
              idiom.tone != null ||
              idiom.chatExample != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.saffron.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (idiom.tone != null) ...[
                    Text(
                      'TONE · ${idiom.tone!.toUpperCase()}',
                      style: const TextStyle(
                        color: AppColors.terracotta,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    if (idiom.usageContext != null || idiom.chatExample != null)
                      const SizedBox(height: 6),
                  ],
                  if (idiom.usageContext != null) ...[
                    const Text(
                      'WHEN TO USE IT',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      idiom.usageContext!,
                      style: const TextStyle(fontSize: 12, height: 1.35),
                    ),
                  ],
                  if (idiom.chatExample != null) ...[
                    if (idiom.usageContext != null) const SizedBox(height: 7),
                    const Text(
                      'CHAT EXAMPLE',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      idiom.chatExample!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (idiom.romanTransliteration?.isNotEmpty == true) ...[
            const SizedBox(height: 5),
            Text(
              idiom.romanTransliteration!,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                TextButton.icon(
                  onPressed: () => _copyIdiomText(context, idiom),
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy text'),
                ),
                TextButton.icon(
                  onPressed: () {
                    final themeRepository =
                        RepositoryProvider.of<ThemeRepository>(context);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SharePreviewPage(
                          idiom: idiom,
                          themeRepository: themeRepository,
                        ),
                      ),
                    );
                  },
                  icon: Icon(
                    kIsWeb
                        ? Icons.visibility_outlined
                        : Icons.ios_share_rounded,
                    size: 17,
                  ),
                  label: Text(kIsWeb ? 'Preview' : 'Preview & share'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _copyIdiomText(BuildContext context, Idiom idiom) async {
  try {
    await Clipboard.setData(ClipboardData(text: idiom.shareText));
  } on PlatformException catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copy failed: ${error.message ?? error.code}')),
    );
    return;
  }

  if (!context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Saying copied')));
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.terracotta, size: 30),
          const SizedBox(height: 11),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

String _categoryTitle(String categoryId) {
  return switch (categoryId) {
    'funny' => 'Funny',
    'daily_chat' => 'Daily Chat',
    'roasting' => 'Roasting',
    'swag' => 'Swag',
    'trending_now' => 'Trending Now',
    'yaarana' => 'Yaarana',
    _ => 'Sayings',
  };
}
