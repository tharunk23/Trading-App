import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/profile/profile_sheet.dart';
import '../../features/search/search_overlay.dart';

/// App-wide top bar: logo + name on the left, search and profile on the right.
class AppTopBar extends ConsumerWidget implements PreferredSizeWidget {
  const AppTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.candlestick_chart, size: 20, color: scheme.onPrimary),
          ),
          const SizedBox(width: 10),
          const Text('Trading App', style: TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Search stocks',
          icon: const Icon(Icons.search),
          onPressed: () => showSearchOverlay(context),
        ),
        IconButton(
          tooltip: 'Profile',
          icon: CircleAvatar(
            radius: 15,
            backgroundColor: scheme.primaryContainer,
            child: Icon(Icons.person, size: 18, color: scheme.onPrimaryContainer),
          ),
          onPressed: () => showProfileSheet(context, ref),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}