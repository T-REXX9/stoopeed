import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mime/mime.dart';
import 'package:open_filex/open_filex.dart';

import '../../../application/app_controller.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/stoopeed_ui.dart';
import '../../../theme/stoopeed_theme.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);
    final chats = state.filteredChats;
    final pinned = chats.where((chat) => chat.pinned).toList();

    return StoopeedScaffold(
      currentTab: AppTab.chats,
      appBar: ObsidianAppBar(
        title: 'STOOPEED',
        subtitle: 'Encrypted comms',
        actions: [
          IconButton(
            onPressed: () => context.go('/profile'),
            icon: const Icon(Icons.light_mode_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: StoopeedColors.primary,
        foregroundColor: const Color(0xFF002022),
        onPressed: () => context.go('/contacts'),
        child: const Icon(Icons.add_comment_outlined),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
          children: [
            TextField(
              onChanged: controller.setChatSearchQuery,
              decoration: const InputDecoration(
                hintText: 'LOCATE CONNECTION...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const EyebrowLabel('Priority Uplinks'),
                Text(
                  '${pinned.length} ACTIVE',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: StoopeedColors.primary.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: pinned.length,
                separatorBuilder: (_, index) => const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  final chat = pinned[index];
                  final counterpart = state.counterpartForChat(chat.id);
                  return GestureDetector(
                    onTap: () => context.go('/chat/${chat.id}'),
                    child: SizedBox(
                      width: 88,
                      child: Column(
                        children: [
                          OperatorAvatar(
                            label: chat.title,
                            presence: counterpart?.presence ?? chat.presence,
                            size: 68,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            chat.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: StoopeedColors.text),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 26),
            const EyebrowLabel('Secure Channels'),
            const SizedBox(height: 14),
            if (chats.isEmpty)
              const _EmptyChatState()
            else
              for (final chat in chats)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ChatTile(
                    chat: chat,
                    counterpart: state.counterpartForChat(chat.id),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class ChatConversationScreen extends ConsumerStatefulWidget {
  const ChatConversationScreen({super.key, required this.chatId});

  final String chatId;

  @override
  ConsumerState<ChatConversationScreen> createState() =>
      _ChatConversationScreenState();
}

class _ChatConversationScreenState
    extends ConsumerState<ChatConversationScreen> {
  final _composerController = TextEditingController();
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  MessageEntry? _replyingTo;
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appControllerProvider.notifier).openChat(widget.chatId);
      final draft = ref.read(appControllerProvider).draftsByChat[widget.chatId];
      if (draft != null) _composerController.text = draft;
    });
  }

  @override
  void dispose() {
    ref.read(appControllerProvider.notifier).updateTypingState(widget.chatId, false);
    _composerController.dispose();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _composerController.text;
    if (body.trim().isEmpty) return;
    final replyPreview = _replyingTo == null ? null : _replyLabel(_replyingTo);
    await ref
        .read(appControllerProvider.notifier)
        .sendTextMessage(
          widget.chatId,
          body,
          replyPreview: replyPreview,
          replyToMessageId: _replyingTo?.id,
        );
    if (!mounted) return;
    _composerController.clear();
    ref.read(appControllerProvider.notifier).updateTypingState(widget.chatId, false);
    setState(() => _replyingTo = null);
  }

  Future<void> _showAttachmentSheet() async {
    final selected = await showModalBottomSheet<AttachmentKind>(
      context: context,
      backgroundColor: StoopeedColors.surfaceLow,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                _AttachmentOption(
                  kind: AttachmentKind.image,
                  icon: Icons.image_outlined,
                  title: 'Original Image',
                  subtitle: 'No resize. No compression.',
                ),
                _AttachmentOption(
                  kind: AttachmentKind.video,
                  icon: Icons.videocam_outlined,
                  title: 'Original Video',
                  subtitle: 'Retain source format and quality.',
                ),
                _AttachmentOption(
                  kind: AttachmentKind.file,
                  icon: Icons.description_outlined,
                  title: 'File / Document',
                  subtitle: 'Private bucket with 5-day retention.',
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null) {
      await _pickAndSendAttachment(selected);
    }
  }

  Future<void> _pickAndSendAttachment(AttachmentKind kind) async {
    final result = await FilePicker.platform.pickFiles(
      withData: true,
      type: switch (kind) {
        AttachmentKind.image => FileType.image,
        AttachmentKind.video => FileType.video,
        AttachmentKind.file => FileType.any,
      },
    );
    if (result == null || result.files.isEmpty) return;

    final picked = result.files.single;
    if (picked.bytes == null && picked.path == null) return;
    final bytes = picked.bytes ?? await File(picked.path!).readAsBytes();
    final mimeType =
        lookupMimeType(picked.name, headerBytes: bytes) ??
        switch (kind) {
          AttachmentKind.image => 'image/png',
          AttachmentKind.video => 'video/mp4',
          AttachmentKind.file => 'application/octet-stream',
        };
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: StoopeedColors.surfaceLow,
        title: const Text('Send Original Attachment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(picked.name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '${_formatBytes(picked.size)} • $mimeType',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            const Text(
              'This file will upload uncompressed to private Supabase storage and expire after 5 days.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Send'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref.read(appControllerProvider.notifier).sendAttachment(
      widget.chatId,
      kind: kind,
      bytes: bytes,
      fileName: picked.name,
      sizeBytes: picked.size,
      mimeType: mimeType,
      localSourcePath: picked.path,
      metadata: {'mime_type': mimeType},
    );
  }

  Future<void> _showMessageActions(MessageEntry message) async {
    final currentUserId = ref.read(appControllerProvider).currentUserId;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: StoopeedColors.surfaceLow,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Message actions',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  children: ['⚡', '✓', '🔥', '👁']
                      .map(
                        (emoji) => ActionChip(
                          label: Text(emoji),
                          onPressed: () {
                            Navigator.of(context).pop();
                            ref
                                .read(appControllerProvider.notifier)
                                .toggleReaction(
                                  widget.chatId,
                                  message.id,
                                  emoji,
                                );
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.reply_rounded),
                  title: const Text('Reply'),
                  onTap: () {
                    Navigator.of(context).pop();
                    setState(() => _replyingTo = message);
                    _focusNode.requestFocus();
                  },
                ),
                if (message.attachment != null &&
                    !message.attachment!.isExpired)
                  ListTile(
                    leading: const Icon(Icons.download_rounded),
                    title: const Text('Download original'),
                    onTap: () async {
                      Navigator.of(context).pop();
                      final outputPath = await ref
                          .read(appControllerProvider.notifier)
                          .startDownload(widget.chatId, message.id);
                      if (outputPath != null) {
                        await OpenFilex.open(outputPath);
                      }
                    },
                  ),
                if (message.attachment?.uploadFailed == true)
                  ListTile(
                    leading: const Icon(Icons.refresh_rounded),
                    title: const Text('Retry upload'),
                    onTap: () {
                      Navigator.of(context).pop();
                      ref
                          .read(appControllerProvider.notifier)
                          .retryAttachmentUpload(widget.chatId, message.id);
                    },
                  ),
                if (message.attachment?.downloadFailed == true)
                  ListTile(
                    leading: const Icon(Icons.refresh_rounded),
                    title: const Text('Retry download'),
                    onTap: () async {
                      Navigator.of(context).pop();
                      final outputPath = await ref
                          .read(appControllerProvider.notifier)
                          .retryAttachmentDownload(widget.chatId, message.id);
                      if (outputPath != null) {
                        await OpenFilex.open(outputPath);
                      }
                    },
                  ),
                if (message.isOutgoing(currentUserId) && !message.deleted)
                  ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: const Text('Edit'),
                    onTap: () {
                      Navigator.of(context).pop();
                      _showEditDialog(message);
                    },
                  ),
                if (message.isOutgoing(currentUserId) && !message.deleted)
                  ListTile(
                    leading: const Icon(Icons.delete_outline_rounded),
                    title: const Text('Delete'),
                    onTap: () {
                      Navigator.of(context).pop();
                      ref
                          .read(appControllerProvider.notifier)
                          .deleteMessage(widget.chatId, message.id);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showEditDialog(MessageEntry message) async {
    final controller = TextEditingController(text: message.body);
    final updated = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: StoopeedColors.surfaceLow,
        title: const Text('Edit message'),
        content: TextField(controller: controller, maxLines: 4),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (updated != null) {
      ref
          .read(appControllerProvider.notifier)
          .editMessage(widget.chatId, message.id, updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final chat = state.chatById(widget.chatId);
    if (chat == null) {
      return StoopeedScaffold(
        currentTab: AppTab.chats,
        appBar: ObsidianAppBar(
          title: 'STOOPEED',
          subtitle: 'Secure channel unavailable',
          leading: IconButton(
            onPressed: () => context.go('/chats'),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        body: const SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 120),
            child: _EmptyChatState(
              title: 'No conversation available yet.',
              body:
                  'Sign in, then start with Saved Messages or create a chat once more operators join the network.',
            ),
          ),
        ),
      );
    }
    final counterpart = state.counterpartForChat(chat.id);
    final draft = state.draftsByChat[widget.chatId] ?? '';
    if (!_focusNode.hasFocus && _composerController.text != draft) {
      _composerController.text = draft;
      _composerController.selection = TextSelection.collapsed(
        offset: _composerController.text.length,
      );
    }

    final query = _searchController.text.trim().toLowerCase();
    final messages = state.messagesFor(chat.id).where((message) {
      if (query.isEmpty) return true;
      final attachmentName = message.attachment?.fileName ?? '';
      return message.body.toLowerCase().contains(query) ||
          attachmentName.toLowerCase().contains(query);
    }).toList();

    return StoopeedScaffold(
      currentTab: chat.savedMessages ? AppTab.saved : AppTab.chats,
      appBar: ObsidianAppBar(
        title: chat.title,
        subtitle: chat.savedMessages
            ? 'Private self-chat'
            : counterpart?.presence == OperatorPresence.online
            ? 'Online'
            : counterpart?.lastSeenAt == null
            ? counterpart?.handle ?? chat.handle
            : 'Last seen ${DateFormat('MMM d, HH:mm').format(counterpart!.lastSeenAt!)}',
        leading: IconButton(
          onPressed: () => context.go(chat.savedMessages ? '/saved' : '/chats'),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: [
          IconButton(
            onPressed: () => setState(() => _showSearch = !_showSearch),
            icon: Icon(
              _showSearch ? Icons.close_rounded : Icons.search_rounded,
            ),
          ),
          IconButton(
            onPressed: () =>
                ref.read(appControllerProvider.notifier).togglePin(chat.id),
            icon: Icon(
              chat.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_showSearch)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search messages',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                children: [
                  Center(
                    child: StatusChip(
                      label:
                          'Today // ${DateFormat('HH:mm').format(DateTime.now())}',
                      color: StoopeedColors.outline,
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (final message in messages)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _MessageBubble(
                        message: message,
                        currentUserId: state.currentUserId,
                        onLongPress: () => _showMessageActions(message),
                      ),
                    ),
                  if (chat.typing)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: StoopeedColors.surfaceLow,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text(
                          '${counterpart?.displayName ?? 'Operator'} is typing...',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 96),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: StoopeedColors.surfaceLow.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Column(
                children: [
                  if (_replyingTo != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: StoopeedColors.surfaceHigh,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Replying to ${_replyLabel(_replyingTo)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _replyingTo = null),
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      IconButton(
                        onPressed: _showAttachmentSheet,
                        icon: const Icon(Icons.add_circle_outline_rounded),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _composerController,
                          focusNode: _focusNode,
                          minLines: 1,
                          maxLines: 4,
                          onChanged: (value) {
                            final controller = ref.read(
                              appControllerProvider.notifier,
                            );
                            controller.updateDraft(widget.chatId, value);
                            controller.updateTypingState(
                              widget.chatId,
                              value.trim().isNotEmpty,
                            );
                          },
                          decoration: const InputDecoration(
                            hintText: 'Input encrypted data...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          backgroundColor: StoopeedColors.primary,
                          foregroundColor: const Color(0xFF002022),
                        ),
                        onPressed: _send,
                        child: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _replyLabel(MessageEntry? message) {
    if (message == null) return '';
    if (message.attachment != null) return message.attachment!.fileName;
    final body = message.body.trim();
    return body.isEmpty ? 'Message' : body;
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({required this.chat, required this.counterpart});

  final ChatThread chat;
  final OperatorProfile? counterpart;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/chat/${chat.id}'),
      borderRadius: BorderRadius.circular(26),
      child: ObsidianPanel(
        child: Row(
          children: [
            OperatorAvatar(
              label: chat.title,
              presence: counterpart?.presence ?? chat.presence,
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
                          chat.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        _formatChatTime(chat.lastActivity),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    chat.typing ? 'typing...' : chat.lastMessagePreview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: chat.typing
                          ? StoopeedColors.primary
                          : StoopeedColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (chat.unreadCount > 0) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: StoopeedColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${chat.unreadCount}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: StoopeedColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatChatTime(DateTime dateTime) {
    final now = DateTime.now();
    if (DateUtils.dateOnly(dateTime) == DateUtils.dateOnly(now)) {
      return DateFormat('HH:mm').format(dateTime);
    }
    if (now.difference(dateTime).inDays < 2) return 'YESTERDAY';
    return DateFormat('MMM d').format(dateTime).toUpperCase();
  }
}

class _EmptyChatState extends StatelessWidget {
  const _EmptyChatState({
    this.title = 'No secure channels yet.',
    this.body =
        'This account is connected to Supabase, but no chats have been created for it yet.',
  });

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

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.currentUserId,
    required this.onLongPress,
  });

  final MessageEntry message;
  final String currentUserId;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final outgoing = message.isOutgoing(currentUserId);
    final attachment = message.attachment;
    final replyPreview = message.replyPreview?.trim();

    return Align(
      alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            crossAxisAlignment: outgoing
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(attachment == null ? 16 : 12),
                decoration: BoxDecoration(
                  color: outgoing
                      ? StoopeedColors.surfaceHighest
                      : StoopeedColors.surfaceLow,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(24),
                    topRight: const Radius.circular(24),
                    bottomLeft: Radius.circular(outgoing ? 24 : 6),
                    bottomRight: Radius.circular(outgoing ? 6 : 24),
                  ),
                  border: outgoing
                      ? Border.all(
                          color: StoopeedColors.primary.withValues(alpha: 0.1),
                        )
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (replyPreview != null && replyPreview.isNotEmpty) ...[
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          replyPreview,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                    if (attachment != null) ...[
                      _AttachmentCard(attachment: attachment),
                      if (message.body.isNotEmpty) const SizedBox(height: 12),
                    ],
                    if (message.body.isNotEmpty)
                      Text(
                        message.deleted
                            ? 'Message removed by operator.'
                            : message.body,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontStyle: message.deleted
                              ? FontStyle.italic
                              : FontStyle.normal,
                          color: message.deleted
                              ? StoopeedColors.outline
                              : StoopeedColors.text,
                        ),
                      ),
                    if (message.editedAt != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'edited',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ],
                ),
              ),
              if (message.reactions.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: message.reactions
                      .map(
                        (reaction) => StatusChip(
                          label: '${reaction.emoji} ${reaction.total}',
                          color: StoopeedColors.primary,
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    DateFormat('HH:mm').format(message.sentAt),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  if (outgoing) ...[
                    const SizedBox(width: 4),
                    Icon(
                      switch (message.deliveryState) {
                        DeliveryState.sending => Icons.schedule_rounded,
                        DeliveryState.sent => Icons.done_rounded,
                        DeliveryState.delivered => Icons.done_all_rounded,
                        DeliveryState.seen => Icons.visibility_rounded,
                        DeliveryState.failed => Icons.error_outline_rounded,
                      },
                      size: 16,
                      color: switch (message.deliveryState) {
                        DeliveryState.seen => StoopeedColors.secondary,
                        DeliveryState.failed => StoopeedColors.danger,
                        _ => StoopeedColors.outline,
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttachmentCard extends StatelessWidget {
  const _AttachmentCard({required this.attachment});

  final AttachmentPayload attachment;

  @override
  Widget build(BuildContext context) {
    if (attachment.isExpired) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.hourglass_disabled_rounded,
              color: StoopeedColors.danger,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${attachment.fileName} expired after 5 days and is no longer available.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    final chipColor = attachment.isExpiringSoon
        ? StoopeedColors.warning
        : StoopeedColors.tertiary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [Color(0xFF1F2931), Color(0xFF111114)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: attachment.kind == AttachmentKind.file ? 2.8 : 1.7,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Icon(
                      switch (attachment.kind) {
                        AttachmentKind.image => Icons.image_outlined,
                        AttachmentKind.video =>
                          Icons.play_circle_outline_rounded,
                        AttachmentKind.file => Icons.description_outlined,
                      },
                      color: StoopeedColors.primary,
                      size: 42,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusChip(
                    label: attachment.detailsLabel,
                    color: StoopeedColors.primary,
                  ),
                  StatusChip(
                    label: attachment.isExpiringSoon
                        ? 'Expires soon'
                        : 'Expires 5d',
                    color: chipColor,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                attachment.fileName,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 4),
              Text(
                attachment.fileSizeLabel,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (attachment.uploadProgress case final progress?
                  when progress < 1) ...[
                const SizedBox(height: 12),
                ProgressMeter(progress: progress),
              ],
              if (attachment.uploadFailed) ...[
                const SizedBox(height: 12),
                Text(
                  attachment.transferError.isEmpty
                      ? 'Upload failed. Retry from the attachment actions.'
                      : attachment.transferError,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: StoopeedColors.danger,
                  ),
                ),
              ],
              if (attachment.downloadProgress case final progress?
                  when progress < 1) ...[
                const SizedBox(height: 12),
                ProgressMeter(
                  progress: progress,
                  color: StoopeedColors.secondary,
                ),
              ],
              if (attachment.downloadProgress == 1) ...[
                const SizedBox(height: 12),
                const StatusChip(
                  label: 'Downloaded',
                  color: StoopeedColors.secondary,
                ),
              ],
              if (attachment.downloadFailed) ...[
                const SizedBox(height: 12),
                Text(
                  attachment.transferError.isEmpty
                      ? 'Download failed. Retry from the attachment actions.'
                      : attachment.transferError,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: StoopeedColors.danger,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AttachmentOption extends StatelessWidget {
  const _AttachmentOption({
    required this.kind,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final AttachmentKind kind;
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: StoopeedColors.primary),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: () => Navigator.of(context).pop(kind),
    );
  }
}

String _formatBytes(int bytes) {
  if (bytes >= 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  if (bytes >= 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  return '$bytes B';
}
