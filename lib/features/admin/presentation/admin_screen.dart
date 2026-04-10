import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../application/app_controller.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/stoopeed_ui.dart';
import '../../../theme/stoopeed_theme.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  bool _refreshing = false;
  final Set<String> _busyUserIds = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshUsers();
    });
  }

  Future<void> _refreshUsers() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await ref.read(appControllerProvider.notifier).refreshModerationUsers();
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  Future<void> _approve(ModeratedUser user) async {
    setState(() => _busyUserIds.add(user.id));
    try {
      await ref.read(appControllerProvider.notifier).approveUser(user.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${user.handle} approved.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() => _busyUserIds.remove(user.id));
      }
    }
  }

  Future<void> _ban(ModeratedUser user) async {
    final reasonController = TextEditingController(
      text: user.banReason ?? 'Banned by administrator.',
    );
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: StoopeedColors.surfaceLow,
        title: Text('Ban ${user.handle}?'),
        content: TextField(
          controller: reasonController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason',
            hintText: 'Why should this user be banned?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: StoopeedColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(reasonController.text),
            child: const Text('Ban User'),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null) return;

    setState(() => _busyUserIds.add(user.id));
    try {
      await ref
          .read(appControllerProvider.notifier)
          .banUser(user.id, reason: reason.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${user.handle} banned.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() => _busyUserIds.remove(user.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final users = state.filteredModerationUsers;
    final pendingUsers = users
        .where((user) => user.status == ModerationStatus.pending)
        .toList();
    final approvedCount = state.moderationUsers
        .where((user) => user.status == ModerationStatus.approved)
        .length;
    final bannedCount = state.moderationUsers
        .where((user) => user.status == ModerationStatus.banned)
        .length;

    return StoopeedScaffold(
      currentTab: AppTab.profile,
      appBar: ObsidianAppBar(
        title: 'STOOPEED',
        subtitle: 'Admin protocol',
        actions: [
          IconButton(
            onPressed: _refreshing ? null : _refreshUsers,
            icon: Icon(
              _refreshing ? Icons.sync_rounded : Icons.refresh_rounded,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
          children: [
            ObsidianPanel(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusChip(
                    label: 'System Root Access',
                    color: StoopeedColors.tertiary,
                    filled: true,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'ADMIN_PROTOCOL',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 44,
                      height: 0.94,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Approve incoming operators, revoke access instantly, and monitor the current network roster from one hardened surface.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: StoopeedColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _MetricPanel(
                    label: 'Pending',
                    value: pendingUsers.length.toString(),
                    color: StoopeedColors.tertiary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricPanel(
                    label: 'Approved',
                    value: approvedCount.toString(),
                    color: StoopeedColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricPanel(
                    label: 'Banned',
                    value: bannedCount.toString(),
                    color: StoopeedColors.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              onChanged: ref
                  .read(appControllerProvider.notifier)
                  .setModerationSearchQuery,
              decoration: const InputDecoration(
                hintText: 'QUERY USERNAME OR EMAIL...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 24),
            const EyebrowLabel('Approval Queue'),
            const SizedBox(height: 12),
            if (pendingUsers.isEmpty)
              const ObsidianPanel(
                child: Text(
                  'No pending users right now. New sign-ups will appear here until you approve or ban them.',
                ),
              )
            else
              for (final user in pendingUsers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _AdminUserCard(
                    user: user,
                    currentUserId: state.currentUserId,
                    busy: _busyUserIds.contains(user.id),
                    onApprove: () => _approve(user),
                    onBan: () => _ban(user),
                  ),
                ),
            const SizedBox(height: 24),
            const EyebrowLabel('All Nodes'),
            const SizedBox(height: 12),
            if (users.isEmpty)
              const ObsidianPanel(
                child: Text(
                  'No users have been registered in the project yet.',
                ),
              )
            else
              for (final user in users)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _AdminUserCard(
                    user: user,
                    currentUserId: state.currentUserId,
                    busy: _busyUserIds.contains(user.id),
                    onApprove: () => _approve(user),
                    onBan: () => _ban(user),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _MetricPanel extends StatelessWidget {
  const _MetricPanel({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ObsidianPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EyebrowLabel(label, color: color),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(color: StoopeedColors.text),
          ),
        ],
      ),
    );
  }
}

class _AdminUserCard extends StatelessWidget {
  const _AdminUserCard({
    required this.user,
    required this.currentUserId,
    required this.busy,
    required this.onApprove,
    required this.onBan,
  });

  final ModeratedUser user;
  final String currentUserId;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onBan;

  @override
  Widget build(BuildContext context) {
    final isSelf = user.id == currentUserId;
    final approveLabel = user.status == ModerationStatus.banned
        ? 'Restore'
        : 'Approve';

    return ObsidianPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OperatorAvatar(
                label: user.displayName,
                presence: user.status == ModerationStatus.approved
                    ? OperatorPresence.online
                    : user.status == ModerationStatus.pending
                    ? OperatorPresence.away
                    : OperatorPresence.offline,
                square: true,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            user.displayName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        StatusChip(
                          label: user.role == AccountRole.admin
                              ? 'Admin'
                              : user.status.name,
                          color: user.role == AccountRole.admin
                              ? StoopeedColors.tertiary
                              : switch (user.status) {
                                  ModerationStatus.pending =>
                                    StoopeedColors.tertiary,
                                  ModerationStatus.approved =>
                                    StoopeedColors.primary,
                                  ModerationStatus.banned =>
                                    StoopeedColors.danger,
                                },
                          filled: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${user.handle} • ${user.email}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: StoopeedColors.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        StatusChip(
                          label: 'Joined ${_relative(user.createdAt)}',
                        ),
                        if (user.lastSignInAt != null)
                          StatusChip(
                            label: 'Last auth ${_relative(user.lastSignInAt!)}',
                            color: StoopeedColors.secondary,
                          ),
                        if (isSelf)
                          const StatusChip(
                            label: 'Current session',
                            color: StoopeedColors.outline,
                          ),
                      ],
                    ),
                    if (user.banReason?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 10),
                      Text(
                        user.banReason!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: StoopeedColors.danger,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (user.status != ModerationStatus.approved)
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: StoopeedColors.primary,
                      foregroundColor: const Color(0xFF002022),
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: busy ? null : onApprove,
                    child: Text(busy ? 'Working...' : approveLabel),
                  ),
                ),
              if (user.status != ModerationStatus.approved &&
                  user.status != ModerationStatus.banned)
                const SizedBox(width: 10),
              if (!isSelf && user.status != ModerationStatus.banned)
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: StoopeedColors.danger,
                      minimumSize: const Size.fromHeight(46),
                      side: BorderSide(
                        color: StoopeedColors.danger.withValues(alpha: 0.25),
                      ),
                    ),
                    onPressed: busy ? null : onBan,
                    child: const Text('Ban'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _relative(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    if (difference.inMinutes < 1) return 'just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return DateFormat('MMM d').format(dateTime);
  }
}
