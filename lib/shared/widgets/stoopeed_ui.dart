import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models.dart';
import '../../theme/stoopeed_theme.dart';

class StoopeedScaffold extends StatelessWidget {
  const StoopeedScaffold({
    super.key,
    required this.body,
    required this.currentTab,
    this.appBar,
    this.floatingActionButton,
    this.showBottomNavigation = true,
    this.extendBody = true,
  });

  final Widget body;
  final AppTab currentTab;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final bool showBottomNavigation;
  final bool extendBody;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: extendBody,
      backgroundColor: StoopeedColors.background,
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: showBottomNavigation
          ? _BottomNavigationBar(currentTab: currentTab)
          : null,
      body: Stack(children: [const _ObsidianBackdrop(), body]),
    );
  }
}

class ObsidianAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ObsidianAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 72,
      centerTitle: false,
      automaticallyImplyLeading: false,
      leading: leading,
      titleSpacing: 20,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: StoopeedColors.primary,
              letterSpacing: 0.8,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: StoopeedColors.outline),
            ),
        ],
      ),
      actions: actions,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              color: StoopeedColors.background.withValues(alpha: 0.72),
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ObsidianPanel extends StatelessWidget {
  const ObsidianPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 28,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: StoopeedColors.surfaceLow.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: child,
    );
  }
}

class EyebrowLabel extends StatelessWidget {
  const EyebrowLabel(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: Theme.of(
        context,
      ).textTheme.labelMedium?.copyWith(color: color ?? StoopeedColors.outline),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.color = StoopeedColors.primary,
    this.filled = false,
  });

  final String label;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: filled
            ? color.withValues(alpha: 0.14)
            : StoopeedColors.surfaceHighest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}

class OperatorAvatar extends StatelessWidget {
  const OperatorAvatar({
    super.key,
    required this.label,
    this.size = 52,
    this.presence = OperatorPresence.offline,
    this.square = false,
  });

  final String label;
  final double size;
  final OperatorPresence presence;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final radius = square ? 18.0 : size;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: const LinearGradient(
              colors: [Color(0xFF1A2127), Color(0xFF203D4C), Color(0xFF151518)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: StoopeedColors.primary.withValues(alpha: 0.16),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            _initials(label),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Positioned(
          right: -1,
          bottom: -1,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: _presenceColor(presence),
              shape: BoxShape.circle,
              border: Border.all(color: StoopeedColors.background, width: 2),
              boxShadow: [
                BoxShadow(
                  color: _presenceColor(presence).withValues(alpha: 0.45),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _initials(String value) {
    final chunks = value
        .split(RegExp(r'[_\s]+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return chunks.isEmpty ? 'S' : chunks;
  }

  static Color _presenceColor(OperatorPresence presence) {
    switch (presence) {
      case OperatorPresence.online:
        return StoopeedColors.primary;
      case OperatorPresence.away:
        return StoopeedColors.warning;
      case OperatorPresence.offline:
        return StoopeedColors.outline;
    }
  }
}

class ProgressMeter extends StatelessWidget {
  const ProgressMeter({
    super.key,
    required this.progress,
    this.color = StoopeedColors.primary,
  });

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: 5,
        backgroundColor: StoopeedColors.surfaceHighest,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}

class _BottomNavigationBar extends StatelessWidget {
  const _BottomNavigationBar({required this.currentTab});

  final AppTab currentTab;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: StoopeedColors.surfaceLow.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: AppTab.values
                .map((tab) => _NavItem(tab: tab, currentTab: currentTab))
                .toList(),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.tab, required this.currentTab});

  final AppTab tab;
  final AppTab currentTab;

  @override
  Widget build(BuildContext context) {
    final active = tab == currentTab;
    final icon = switch (tab) {
      AppTab.chats => Icons.chat_bubble_outline_rounded,
      AppTab.contacts => Icons.search_rounded,
      AppTab.saved => Icons.bookmark_border_rounded,
      AppTab.profile => Icons.person_outline_rounded,
      AppTab.about => Icons.info_outline_rounded,
    };
    final route = switch (tab) {
      AppTab.chats => '/chats',
      AppTab.contacts => '/contacts',
      AppTab.saved => '/saved',
      AppTab.profile => '/profile',
      AppTab.about => '/about',
    };

    return GestureDetector(
      onTap: active ? null : () => context.go(route),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutQuint,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: active
              ? StoopeedColors.primary.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(
          icon,
          color: active ? StoopeedColors.primary : StoopeedColors.outline,
        ),
      ),
    );
  }
}

class _ObsidianBackdrop extends StatelessWidget {
  const _ObsidianBackdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(color: StoopeedColors.background),
        Positioned(
          top: -120,
          right: -80,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  StoopeedColors.primary.withValues(alpha: 0.14),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -120,
          left: -120,
          child: Container(
            width: 320,
            height: 320,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  StoopeedColors.secondary.withValues(alpha: 0.12),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
