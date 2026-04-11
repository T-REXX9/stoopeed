import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../application/app_controller.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/stoopeed_ui.dart';
import '../../../theme/stoopeed_theme.dart';

class ContactSearchScreen extends ConsumerWidget {
  const ContactSearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);

    return StoopeedScaffold(
      currentTab: AppTab.contacts,
      appBar: ObsidianAppBar(
        title: 'STOOPEED',
        subtitle: 'Secure locator',
        actions: [
          IconButton(
            onPressed: () => context.go('/profile'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
          children: [
            TextField(
              onChanged: controller.setContactSearchQuery,
              decoration: const InputDecoration(
                hintText: 'Locate User...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 24),
            // Show database search results if query is active
            if (state.contactSearchQuery.trim().isNotEmpty)
              _DatabaseSearchResults(searchQuery: state.contactSearchQuery)
            else ...[
              const EyebrowLabel('Recent Contacts'),
              const SizedBox(height: 12),
              if (state.filteredRecentContacts.isEmpty)
                const _EmptyContactsState(
                  title: 'No recent contacts yet.',
                  body:
                      'Recent operators will appear here after you participate in live chats.',
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.filteredRecentContacts.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.95,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (context, index) {
                    final contact = state.filteredRecentContacts[index];
                    return _RecentContactCard(contact: contact);
                  },
                ),
              const SizedBox(height: 24),
              const EyebrowLabel('Suggested Connections'),
              const SizedBox(height: 12),
              if (state.filteredSuggestedContacts.isEmpty)
                const _EmptyContactsState(
                  title: 'No suggested connections available.',
                  body:
                      'Once other operators share chats with this account, they will surface here.',
                )
              else
                for (final contact in state.filteredSuggestedContacts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _SuggestedContactCard(contact: contact),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyContactsState extends StatelessWidget {
  const _EmptyContactsState({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return ObsidianPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            body,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: StoopeedColors.muted),
          ),
        ],
      ),
    );
  }
}

class _RecentContactCard extends StatelessWidget {
  const _RecentContactCard({required this.contact});

  final ContactSuggestion contact;

  @override
  Widget build(BuildContext context) {
    return ObsidianPanel(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          OperatorAvatar(
            label: contact.username,
            presence: contact.presence,
            size: 68,
          ),
          const SizedBox(height: 12),
          Text(contact.username.toUpperCase(), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            contact.subtitle.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: contact.verified
                  ? StoopeedColors.primary
                  : StoopeedColors.outline,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestedContactCard extends ConsumerWidget {
  const _SuggestedContactCard({required this.contact});

  final ContactSuggestion contact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ObsidianPanel(
      child: Row(
        children: [
          OperatorAvatar(
            label: contact.username,
            presence: contact.presence,
            square: true,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(contact.username.toUpperCase())),
                    if (contact.verified)
                      const StatusChip(
                        label: 'Secure Connection',
                        filled: true,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Mutual nodes: ${contact.mutualCount} • ${contact.subtitle}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: () async {
              try {
                final chatId = await ref
                    .read(appControllerProvider.notifier)
                    .createOrOpenDirectChat(contact.id);
                if (!context.mounted) return;
                if (chatId != null && chatId.isNotEmpty) {
                  context.go('/chat/$chatId');
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Started chat with ${contact.username}')),
                );
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error.toString())),
                );
              }
            },
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            label: const Text('Start Chat'),
          ),
        ],
      ),
    );
  }
}

class _DatabaseSearchResults extends ConsumerWidget {
  const _DatabaseSearchResults({required this.searchQuery});

  final String searchQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(appControllerProvider.notifier);

    return FutureBuilder<List<ContactSuggestion>>(
      future: controller.searchUsersDatabase(searchQuery),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text('Error searching users: ${snapshot.error}'),
          );
        }

        final results = snapshot.data ?? [];

        if (results.isEmpty) {
          return const _EmptyContactsState(
            title: 'No users found.',
            body: 'Try searching with a different username.',
          );
        }

        return Column(
          children: [
            EyebrowLabel('Search Results (${results.length})'),
            const SizedBox(height: 12),
            for (final contact in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SuggestedContactCard(contact: contact),
              ),
          ],
        );
      },
    );
  }
}
