import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../core/config/app_environment.dart';
import '../data/demo_seed.dart';
import '../domain/models.dart';

final appControllerProvider = NotifierProvider<AppController, DemoAppState>(
  AppController.new,
);

class DemoAppState {
  const DemoAppState({
    required this.splashComplete,
    required this.hasAcceptedTerms,
    required this.isAuthenticated,
    required this.supabaseConfigured,
    required this.accountRole,
    required this.moderationStatus,
    required this.currentUserId,
    required this.profiles,
    required this.chats,
    required this.messagesByChat,
    required this.recentContacts,
    required this.suggestedContacts,
    required this.moderationUsers,
    required this.draftsByChat,
    required this.chatSearchQuery,
    required this.contactSearchQuery,
    required this.moderationSearchQuery,
  });

  final bool splashComplete;
  final bool hasAcceptedTerms;
  final bool isAuthenticated;
  final bool supabaseConfigured;
  final AccountRole accountRole;
  final ModerationStatus moderationStatus;
  final String currentUserId;
  final Map<String, OperatorProfile> profiles;
  final List<ChatThread> chats;
  final Map<String, List<MessageEntry>> messagesByChat;
  final List<ContactSuggestion> recentContacts;
  final List<ContactSuggestion> suggestedContacts;
  final List<ModeratedUser> moderationUsers;
  final Map<String, String> draftsByChat;
  final String chatSearchQuery;
  final String contactSearchQuery;
  final String moderationSearchQuery;

  DemoAppState copyWith({
    bool? splashComplete,
    bool? hasAcceptedTerms,
    bool? isAuthenticated,
    bool? supabaseConfigured,
    AccountRole? accountRole,
    ModerationStatus? moderationStatus,
    String? currentUserId,
    Map<String, OperatorProfile>? profiles,
    List<ChatThread>? chats,
    Map<String, List<MessageEntry>>? messagesByChat,
    List<ContactSuggestion>? recentContacts,
    List<ContactSuggestion>? suggestedContacts,
    List<ModeratedUser>? moderationUsers,
    Map<String, String>? draftsByChat,
    String? chatSearchQuery,
    String? contactSearchQuery,
    String? moderationSearchQuery,
  }) {
    return DemoAppState(
      splashComplete: splashComplete ?? this.splashComplete,
      hasAcceptedTerms: hasAcceptedTerms ?? this.hasAcceptedTerms,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      supabaseConfigured: supabaseConfigured ?? this.supabaseConfigured,
      accountRole: accountRole ?? this.accountRole,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      currentUserId: currentUserId ?? this.currentUserId,
      profiles: profiles ?? this.profiles,
      chats: chats ?? this.chats,
      messagesByChat: messagesByChat ?? this.messagesByChat,
      recentContacts: recentContacts ?? this.recentContacts,
      suggestedContacts: suggestedContacts ?? this.suggestedContacts,
      moderationUsers: moderationUsers ?? this.moderationUsers,
      draftsByChat: draftsByChat ?? this.draftsByChat,
      chatSearchQuery: chatSearchQuery ?? this.chatSearchQuery,
      contactSearchQuery: contactSearchQuery ?? this.contactSearchQuery,
      moderationSearchQuery:
          moderationSearchQuery ?? this.moderationSearchQuery,
    );
  }

  OperatorProfile get currentProfile => profiles[currentUserId]!;

  bool get isAdmin => accountRole == AccountRole.admin;

  bool get canUseMessenger =>
      isAuthenticated && moderationStatus == ModerationStatus.approved;

  ChatThread? chatById(String chatId) =>
      chats.firstWhereOrNull((chat) => chat.id == chatId);

  List<MessageEntry> messagesFor(String chatId) =>
      List.unmodifiable(messagesByChat[chatId] ?? const []);

  OperatorProfile? counterpartForChat(String chatId) {
    final chat = chatById(chatId);
    if (chat == null || chat.savedMessages) return currentProfile;
    final counterpartId = chat.participantIds.firstWhereOrNull(
      (id) => id != currentUserId,
    );
    if (counterpartId == null) return null;
    return profiles[counterpartId];
  }

  List<ChatThread> get filteredChats {
    final query = chatSearchQuery.trim().toLowerCase();
    final source = chats.sorted();
    if (query.isEmpty) return source;
    return source
        .where(
          (chat) =>
              chat.title.toLowerCase().contains(query) ||
              chat.handle.toLowerCase().contains(query) ||
              chat.lastMessagePreview.toLowerCase().contains(query),
        )
        .toList();
  }

  List<ContactSuggestion> get filteredRecentContacts {
    final query = contactSearchQuery.trim().toLowerCase();
    if (query.isEmpty) return recentContacts;
    return recentContacts
        .where(
          (contact) =>
              contact.username.toLowerCase().contains(query) ||
              contact.subtitle.toLowerCase().contains(query),
        )
        .toList();
  }

  List<ContactSuggestion> get filteredSuggestedContacts {
    final query = contactSearchQuery.trim().toLowerCase();
    if (query.isEmpty) return suggestedContacts;
    return suggestedContacts
        .where(
          (contact) =>
              contact.username.toLowerCase().contains(query) ||
              contact.subtitle.toLowerCase().contains(query),
        )
        .toList();
  }

  List<ModeratedUser> get filteredModerationUsers {
    final query = moderationSearchQuery.trim().toLowerCase();
    final source = moderationUsers.sortedByCompare(
      (user) => user.createdAt,
      (left, right) => right.compareTo(left),
    );
    if (query.isEmpty) return source;
    return source
        .where(
          (user) =>
              user.username.toLowerCase().contains(query) ||
              user.displayName.toLowerCase().contains(query) ||
              user.email.toLowerCase().contains(query),
        )
        .toList();
  }
}

class AppController extends Notifier<DemoAppState> {
  final _uuid = const Uuid();
  StreamSubscription<AuthState>? _authSubscription;

  @override
  DemoAppState build() {
    final seed = DemoSeed.build();
    final session = AppEnvironment.supabaseEnabled
        ? Supabase.instance.client.auth.currentSession
        : null;
    final bootstrapUser = session?.user;
    final bootstrapProfile = bootstrapUser == null
        ? null
        : OperatorProfile(
            id: bootstrapUser.id,
            username: _deriveUsername(bootstrapUser),
            displayName:
                bootstrapUser.userMetadata?['display_name']?.toString() ??
                bootstrapUser.userMetadata?['username']?.toString() ??
                _deriveUsername(bootstrapUser),
            tagline:
                'Authenticated Supabase operator linked to the StooPeed project.',
            presence: OperatorPresence.online,
            storageUsedLabel: '0 GB / 50 GB',
            storagePercent: 0,
          );
    final initialState = DemoAppState(
      splashComplete: false,
      hasAcceptedTerms: session != null,
      isAuthenticated: session != null,
      supabaseConfigured: AppEnvironment.supabaseEnabled,
      accountRole: AccountRole.member,
      moderationStatus: ModerationStatus.approved,
      currentUserId: bootstrapUser?.id ?? currentOperatorId,
      profiles: {
        ...seed.profiles,
        ...?switch (bootstrapProfile) {
          final profile? => {profile.id: profile},
          null => null,
        },
      },
      chats: seed.chats,
      messagesByChat: seed.messagesByChat,
      recentContacts: seed.recentContacts,
      suggestedContacts: seed.suggestedContacts,
      moderationUsers: const [],
      draftsByChat: const {},
      chatSearchQuery: '',
      contactSearchQuery: '',
      moderationSearchQuery: '',
    );

    ref.onDispose(() => _authSubscription?.cancel());

    if (AppEnvironment.supabaseEnabled) {
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange
          .listen((data) {
            final session = data.session;
            final user = session?.user;
            if (user == null) {
              state = state.copyWith(
                isAuthenticated: false,
                accountRole: AccountRole.member,
                moderationStatus: ModerationStatus.approved,
                currentUserId: currentOperatorId,
                moderationUsers: const [],
                moderationSearchQuery: '',
              );
              return;
            }
            unawaited(_syncSupabaseUser(user, authenticated: true));
          });

      final user = session?.user;
      if (user != null) {
        unawaited(_syncSupabaseUser(user, authenticated: true));
      }
    }

    return initialState;
  }

  void completeSplash() {
    state = state.copyWith(splashComplete: true);
  }

  void acceptTerms() {
    state = state.copyWith(hasAcceptedTerms: true);
  }

  Future<void> signIn({
    required String email,
    required String password,
    String? username,
    bool isRegistration = false,
  }) async {
    if (!state.hasAcceptedTerms) return;

    if (!AppEnvironment.supabaseEnabled) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      state = state.copyWith(isAuthenticated: true);
      return;
    }

    final client = Supabase.instance.client;

    if (isRegistration) {
      await _registerSupabaseUser(
        email: email,
        password: password,
        username: username,
      );

      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw AuthException('Account was created, but sign-in did not complete.');
      }
      await _syncSupabaseUser(user, authenticated: true);
      return;
    }

    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw AuthException('Unable to create authenticated session.');
    }
    await _syncSupabaseUser(user, authenticated: true);
  }

  Future<void> requestPasswordReset(String email) async {
    if (!AppEnvironment.supabaseEnabled) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return;
    }

    await Supabase.instance.client.auth.resetPasswordForEmail(email);
  }

  Future<void> _registerSupabaseUser({
    required String email,
    required String password,
    String? username,
  }) async {
    final normalizedUsername = username?.trim() ?? '';

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'request-signup',
        body: {
          'email': email.trim(),
          'password': password,
          'username': normalizedUsername,
          'display_name': normalizedUsername,
        },
      );

      final data = response.data;
      if (data is Map && data['ok'] == true) {
        return;
      }

      final errorMessage = switch (data) {
        {'error': final Object message} => message.toString(),
        _ => 'Unable to create account right now.',
      };
      throw AuthException(errorMessage);
    } on FunctionException catch (error) {
      final details = error.details;
      final detailMessage = switch (details) {
        {'error': final Object message} => message.toString(),
        _ => null,
      };
      throw AuthException(detailMessage ?? error.reasonPhrase ?? error.toString());
    }
  }

  Future<void> signOut() async {
    if (AppEnvironment.supabaseEnabled) {
      await Supabase.instance.client.auth.signOut();
    }

    state = state.copyWith(
      isAuthenticated: false,
      accountRole: AccountRole.member,
      moderationStatus: ModerationStatus.approved,
      currentUserId: currentOperatorId,
      moderationUsers: const [],
      draftsByChat: const {},
      chatSearchQuery: '',
      contactSearchQuery: '',
      moderationSearchQuery: '',
    );
  }

  void setChatSearchQuery(String value) {
    state = state.copyWith(chatSearchQuery: value);
  }

  void setContactSearchQuery(String value) {
    state = state.copyWith(contactSearchQuery: value);
  }

  void setModerationSearchQuery(String value) {
    state = state.copyWith(moderationSearchQuery: value);
  }

  void openChat(String chatId) {
    _updateChat(chatId, (chat) => chat.copyWith(unreadCount: 0, typing: false));
    if (AppEnvironment.supabaseEnabled && state.isAuthenticated) {
      unawaited(_markChatAsRead(chatId));
    }
  }

  void togglePin(String chatId) {
    final wasPinned = state.chatById(chatId)?.pinned ?? false;
    _updateChat(chatId, (chat) => chat.copyWith(pinned: !chat.pinned));
    if (AppEnvironment.supabaseEnabled && state.isAuthenticated) {
      unawaited(_persistPinnedState(chatId, pinned: !wasPinned));
    }
  }

  void updateDraft(String chatId, String draft) {
    state = state.copyWith(
      draftsByChat: {...state.draftsByChat, chatId: draft},
    );
    if (AppEnvironment.supabaseEnabled && state.isAuthenticated) {
      unawaited(_persistDraft(chatId, draft));
    }
  }

  Future<void> sendTextMessage(
    String chatId,
    String body, {
    String? replyPreview,
    String? replyToMessageId,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return;

    if (AppEnvironment.supabaseEnabled && state.isAuthenticated) {
      final message = await _insertRemoteTextMessage(
        chatId,
        trimmed,
        replyPreview: replyPreview,
        replyToMessageId: replyToMessageId,
      );
      _appendMessage(chatId, message);
      updateDraft(chatId, '');
      return;
    }

    final message = MessageEntry(
      id: _uuid.v4(),
      chatId: chatId,
      senderId: state.currentUserId,
      body: trimmed,
      sentAt: DateTime.now(),
      deliveryState: DeliveryState.sending,
      replyPreview: replyPreview,
    );

    _appendMessage(chatId, message);
    updateDraft(chatId, '');

    await Future<void>.delayed(const Duration(milliseconds: 500));
    _updateMessage(
      chatId,
      message.id,
      (item) => item.copyWith(deliveryState: DeliveryState.sent),
    );

    await Future<void>.delayed(const Duration(milliseconds: 900));
    _updateMessage(
      chatId,
      message.id,
      (item) => item.copyWith(deliveryState: DeliveryState.read),
    );

    if (chatId != savedMessagesChatId) {
      unawaited(_simulateRemoteReply(chatId));
    }
  }

  Future<void> sendAttachment(String chatId, AttachmentKind kind) async {
    final stamp = DateTime.now();
    final attachment = _draftAttachment(kind, stamp);
    final message = MessageEntry(
      id: _uuid.v4(),
      chatId: chatId,
      senderId: state.currentUserId,
      body: 'Original-quality ${kind.name} uplink initiated.',
      sentAt: stamp,
      deliveryState: DeliveryState.sending,
      attachment: attachment.copyWith(uploadProgress: 0.16),
    );

    _appendMessage(chatId, message);

    for (final progress in [0.35, 0.64, 0.88, 1.0]) {
      await Future<void>.delayed(const Duration(milliseconds: 320));
      _updateMessage(
        chatId,
        message.id,
        (item) => item.copyWith(
          attachment: item.attachment?.copyWith(uploadProgress: progress),
          deliveryState: progress >= 1
              ? DeliveryState.sent
              : DeliveryState.sending,
        ),
      );
    }

    await Future<void>.delayed(const Duration(milliseconds: 800));
    _updateMessage(
      chatId,
      message.id,
      (item) => item.copyWith(deliveryState: DeliveryState.read),
    );
  }

  Future<void> startDownload(String chatId, String messageId) async {
    final message = state.messagesFor(chatId).byId(messageId);
    final attachment = message?.attachment;
    if (attachment == null || attachment.isExpired) return;

    for (final progress in [0.15, 0.42, 0.78, 1.0]) {
      await Future<void>.delayed(const Duration(milliseconds: 280));
      _updateMessage(
        chatId,
        messageId,
        (item) => item.copyWith(
          attachment: item.attachment?.copyWith(downloadProgress: progress),
        ),
      );
    }
  }

  void toggleReaction(String chatId, String messageId, String emoji) {
    final message = state.messagesFor(chatId).byId(messageId);
    final hadReaction =
        message?.reactions
            .firstWhereOrNull((item) => item.emoji == emoji)
            ?.hasUser(state.currentUserId) ??
        false;

    _updateMessage(chatId, messageId, (message) {
      final updated = [...message.reactions];
      final index = updated.indexWhere((item) => item.emoji == emoji);

      if (index == -1) {
        updated.add(
          ReactionStamp(emoji: emoji, userIds: [state.currentUserId]),
        );
      } else {
        final reaction = updated[index];
        final users = [...reaction.userIds];
        if (users.contains(state.currentUserId)) {
          users.remove(state.currentUserId);
          if (users.isEmpty) {
            updated.removeAt(index);
          } else {
            updated[index] = reaction.copyWith(userIds: users);
          }
        } else {
          updated[index] = reaction.copyWith(
            userIds: [...users, state.currentUserId],
          );
        }
      }

      return message.copyWith(reactions: updated);
    });

    if (AppEnvironment.supabaseEnabled && state.isAuthenticated) {
      unawaited(_persistReaction(messageId, emoji, addReaction: !hadReaction));
    }
  }

  void editMessage(String chatId, String messageId, String newBody) {
    final trimmed = newBody.trim();
    if (trimmed.isEmpty) return;
    _updateMessage(
      chatId,
      messageId,
      (message) => message.copyWith(body: trimmed, editedAt: DateTime.now()),
    );
    _refreshChatPreview(chatId);
    if (AppEnvironment.supabaseEnabled && state.isAuthenticated) {
      unawaited(_persistEditedMessage(messageId, trimmed));
    }
  }

  void deleteMessage(String chatId, String messageId) {
    _updateMessage(
      chatId,
      messageId,
      (message) =>
          message.copyWith(deleted: true, body: 'Message removed by operator.'),
    );
    _refreshChatPreview(chatId);
    if (AppEnvironment.supabaseEnabled && state.isAuthenticated) {
      unawaited(_persistDeletedMessage(messageId));
    }
  }

  Future<void> refreshModerationUsers() async {
    if (!AppEnvironment.supabaseEnabled || !state.isAdmin) return;

    try {
      final rows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client.rpc('admin_list_users'),
      );
      state = state.copyWith(
        moderationUsers: rows.map(_moderatedUserFromRow).toList(),
      );
    } catch (error, stackTrace) {
      debugPrint('Moderation list refresh failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> approveUser(String userId) async {
    if (!AppEnvironment.supabaseEnabled || !state.isAdmin) return;

    await _updateModerationStatus(
      userId,
      nextStatus: ModerationStatus.approved,
    );
  }

  Future<void> banUser(String userId, {String? reason}) async {
    if (!AppEnvironment.supabaseEnabled || !state.isAdmin) return;

    await _updateModerationStatus(
      userId,
      nextStatus: ModerationStatus.banned,
      reason: reason,
    );
  }

  Future<void> refreshCurrentSession() async {
    if (!AppEnvironment.supabaseEnabled) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await _syncSupabaseUser(user, authenticated: true);
  }

  Future<void> _simulateRemoteReply(String chatId) async {
    _updateChat(chatId, (chat) => chat.copyWith(typing: true));
    await Future<void>.delayed(const Duration(milliseconds: 1200));

    final reply = MessageEntry(
      id: _uuid.v4(),
      chatId: chatId,
      senderId: state.counterpartForChat(chatId)?.id ?? 'nova_9',
      body: _replyForChat(chatId),
      sentAt: DateTime.now(),
      deliveryState: DeliveryState.sent,
    );

    _appendMessage(chatId, reply, incrementUnread: true);
    _updateChat(chatId, (chat) => chat.copyWith(typing: false));
  }

  AttachmentPayload _draftAttachment(AttachmentKind kind, DateTime createdAt) {
    switch (kind) {
      case AttachmentKind.image:
        return AttachmentPayload(
          id: _uuid.v4(),
          kind: kind,
          fileName: 'stoopeed_capture_${createdAt.millisecondsSinceEpoch}.png',
          fileSizeLabel: '18.6 MB',
          detailsLabel: 'PNG // 2160p // original',
          expiresAt: createdAt.add(
            const Duration(days: AppEnvironment.attachmentRetentionDays),
          ),
          storagePath:
              'attachments/uploads/${createdAt.millisecondsSinceEpoch}.png',
        );
      case AttachmentKind.video:
        return AttachmentPayload(
          id: _uuid.v4(),
          kind: kind,
          fileName: 'relay_clip_${createdAt.millisecondsSinceEpoch}.mov',
          fileSizeLabel: '84.2 MB',
          detailsLabel: 'MOV // 4K // original',
          expiresAt: createdAt.add(
            const Duration(days: AppEnvironment.attachmentRetentionDays),
          ),
          storagePath:
              'attachments/uploads/${createdAt.millisecondsSinceEpoch}.mov',
        );
      case AttachmentKind.file:
        return AttachmentPayload(
          id: _uuid.v4(),
          kind: kind,
          fileName: 'sealed_manifest_${createdAt.millisecondsSinceEpoch}.zip',
          fileSizeLabel: '9.4 MB',
          detailsLabel: 'ZIP // checksum retained',
          expiresAt: createdAt.add(
            const Duration(days: AppEnvironment.attachmentRetentionDays),
          ),
          storagePath:
              'attachments/uploads/${createdAt.millisecondsSinceEpoch}.zip',
        );
    }
  }

  String _replyForChat(String chatId) {
    switch (chatId) {
      case 'chat_lyra':
        return 'Acknowledged. Keeping the lane dark and the files uncompressed.';
      case 'chat_ghost':
        return 'Relay stabilized. Presence masked again.';
      default:
        return 'Copy. Original payload preserved and held for 120 hours only.';
    }
  }

  void _appendMessage(
    String chatId,
    MessageEntry message, {
    bool incrementUnread = false,
  }) {
    final messages = [...state.messagesFor(chatId), message]
      ..sort((a, b) => a.sentAt.compareTo(b.sentAt));

    final updatedMessages = {...state.messagesByChat, chatId: messages};
    final preview = message.attachment != null
        ? '${message.attachment!.fileName} secured for 120h.'
        : message.body;

    final chats = state.chats
        .map(
          (chat) => chat.id == chatId
              ? chat.copyWith(
                  lastMessagePreview: preview,
                  lastActivity: message.sentAt,
                  unreadCount: incrementUnread
                      ? chat.unreadCount + 1
                      : chat.savedMessages
                      ? 0
                      : chat.unreadCount,
                )
              : chat,
        )
        .toList();

    state = state.copyWith(chats: chats, messagesByChat: updatedMessages);
  }

  void _updateChat(
    String chatId,
    ChatThread Function(ChatThread chat) transform,
  ) {
    state = state.copyWith(
      chats: state.chats
          .map((chat) => chat.id == chatId ? transform(chat) : chat)
          .toList(),
    );
  }

  void _updateMessage(
    String chatId,
    String messageId,
    MessageEntry Function(MessageEntry message) transform,
  ) {
    final updated = state
        .messagesFor(chatId)
        .map(
          (message) => message.id == messageId ? transform(message) : message,
        )
        .toList();

    state = state.copyWith(
      messagesByChat: {...state.messagesByChat, chatId: updated},
    );
    _refreshChatPreview(chatId);
  }

  void _refreshChatPreview(String chatId) {
    final latest = state.messagesFor(chatId).lastOrNull;
    if (latest == null) return;

    final preview = latest.deleted
        ? 'Message removed.'
        : latest.attachment != null
        ? latest.attachment!.fileName
        : latest.body;

    _updateChat(
      chatId,
      (chat) => chat.copyWith(
        lastMessagePreview: preview,
        lastActivity: latest.sentAt,
      ),
    );
  }

  Future<void> _syncSupabaseUser(
    User user, {
    required bool authenticated,
  }) async {
    final remoteProfile = await _fetchRemoteProfile(user);
    final accountRole = _accountRoleFromValue(
      remoteProfile?['account_role']?.toString(),
    );
    final moderationStatus = _moderationStatusFromValue(
      remoteProfile?['approval_status']?.toString(),
    );
    final generatedUsername =
        (remoteProfile?['username'] as String?)?.trim().isNotEmpty == true
        ? (remoteProfile?['username'] as String).trim()
        : _deriveUsername(user);
    final displayName =
        (remoteProfile?['display_name'] as String?)?.trim().isNotEmpty == true
        ? (remoteProfile?['display_name'] as String).trim()
        : generatedUsername;
    final tagline =
        (remoteProfile?['bio'] as String?)?.trim().isNotEmpty == true
        ? (remoteProfile?['bio'] as String).trim()
        : 'Authenticated Supabase operator linked to the StooPeed project.';

    final profile = OperatorProfile(
      id: user.id,
      username: generatedUsername,
      displayName: displayName,
      tagline: tagline,
      presence: OperatorPresence.online,
      storageUsedLabel: '0 GB / 50 GB',
      storagePercent: 0,
    );

    state = state.copyWith(
      isAuthenticated: authenticated,
      hasAcceptedTerms: true,
      accountRole: accountRole,
      moderationStatus: moderationStatus,
      currentUserId: user.id,
      profiles: {...state.profiles, user.id: profile},
      moderationUsers: accountRole == AccountRole.admin
          ? state.moderationUsers
          : const [],
      moderationSearchQuery: accountRole == AccountRole.admin
          ? state.moderationSearchQuery
          : '',
    );

    if (authenticated && moderationStatus == ModerationStatus.approved) {
      await _hydrateSupabaseWorkspace(user, currentProfile: profile);
      if (accountRole == AccountRole.admin) {
        await refreshModerationUsers();
      }
      return;
    }

    state = state.copyWith(
      chats: const [],
      messagesByChat: const {},
      recentContacts: const [],
      suggestedContacts: const [],
      moderationUsers: accountRole == AccountRole.admin
          ? state.moderationUsers
          : const [],
      draftsByChat: const {},
    );
  }

  Future<Map<String, dynamic>?> _fetchRemoteProfile(User user) async {
    if (!AppEnvironment.supabaseEnabled) return null;

    try {
      final profile = await Supabase.instance.client
          .from('profiles')
          .select(
            'id, username, display_name, bio, account_role, approval_status',
          )
          .eq('id', user.id)
          .maybeSingle();
      return profile;
    } catch (_) {
      return null;
    }
  }

  String _deriveUsername(User user) {
    final metaUsername = user.userMetadata?['username']?.toString().trim();
    if (metaUsername != null && metaUsername.isNotEmpty) {
      return metaUsername;
    }

    final email = user.email ?? 'operator';
    final local = email
        .split('@')
        .first
        .replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    return '${local}_${user.id.substring(0, 8)}'.toLowerCase();
  }

  Future<MessageEntry> _insertRemoteTextMessage(
    String chatId,
    String body, {
    String? replyPreview,
    String? replyToMessageId,
  }) async {
    final row = Map<String, dynamic>.from(
      await Supabase.instance.client
          .from('messages')
          .insert({
            'chat_id': chatId,
            'sender_id': state.currentUserId,
            'body': body,
            ...?switch (replyToMessageId) {
              final replyId? => {'reply_to_message_id': replyId},
              null => null,
            },
          })
          .select(
            'id, chat_id, sender_id, body, reply_to_message_id, edited_at, deleted_at, created_at',
          )
          .single(),
    );

    return MessageEntry(
      id: row['id']?.toString() ?? _uuid.v4(),
      chatId: row['chat_id']?.toString() ?? chatId,
      senderId: row['sender_id']?.toString() ?? state.currentUserId,
      body: row['body']?.toString() ?? body,
      sentAt: _parseDateTime(row['created_at']) ?? DateTime.now(),
      deliveryState: DeliveryState.sent,
      editedAt: _parseDateTime(row['edited_at']),
      deleted: row['deleted_at'] != null,
      replyPreview: replyPreview,
    );
  }

  Future<void> _persistDraft(String chatId, String draft) async {
    try {
      final drafts = Supabase.instance.client.from('message_drafts');
      if (draft.trim().isEmpty) {
        await drafts
            .delete()
            .eq('chat_id', chatId)
            .eq('user_id', state.currentUserId);
        return;
      }

      await drafts.upsert({
        'chat_id': chatId,
        'user_id': state.currentUserId,
        'draft_body': draft,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'chat_id,user_id');
    } catch (error, stackTrace) {
      debugPrint('Draft persistence failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _persistPinnedState(
    String chatId, {
    required bool pinned,
  }) async {
    try {
      final pins = Supabase.instance.client.from('pinned_chats');
      if (!pinned) {
        await pins
            .delete()
            .eq('chat_id', chatId)
            .eq('user_id', state.currentUserId);
        return;
      }

      await pins.upsert({
        'chat_id': chatId,
        'user_id': state.currentUserId,
        'pinned_order': 0,
      }, onConflict: 'chat_id,user_id');
    } catch (error, stackTrace) {
      debugPrint('Pin persistence failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _persistReaction(
    String messageId,
    String emoji, {
    required bool addReaction,
  }) async {
    try {
      final reactions = Supabase.instance.client.from('message_reactions');
      if (!addReaction) {
        await reactions
            .delete()
            .eq('message_id', messageId)
            .eq('user_id', state.currentUserId)
            .eq('emoji', emoji);
        return;
      }

      await reactions.insert({
        'message_id': messageId,
        'user_id': state.currentUserId,
        'emoji': emoji,
      });
    } catch (error, stackTrace) {
      debugPrint('Reaction persistence failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _persistEditedMessage(String messageId, String body) async {
    try {
      await Supabase.instance.client
          .from('messages')
          .update({
            'body': body,
            'edited_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', messageId);
    } catch (error, stackTrace) {
      debugPrint('Message edit persistence failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _persistDeletedMessage(String messageId) async {
    try {
      await Supabase.instance.client
          .from('messages')
          .update({
            'body': '',
            'deleted_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', messageId);
    } catch (error, stackTrace) {
      debugPrint('Message delete persistence failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _markChatAsRead(String chatId) async {
    final unreadMessages = state
        .messagesFor(chatId)
        .where((message) => message.senderId != state.currentUserId);
    final rows = unreadMessages
        .map(
          (message) => {
            'message_id': message.id,
            'user_id': state.currentUserId,
          },
        )
        .toList();
    if (rows.isEmpty) return;

    try {
      await Supabase.instance.client
          .from('message_reads')
          .upsert(
            rows,
            onConflict: 'message_id,user_id',
            ignoreDuplicates: true,
          );
    } catch (error, stackTrace) {
      debugPrint('Read receipt persistence failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _updateModerationStatus(
    String userId, {
    required ModerationStatus nextStatus,
    String? reason,
  }) async {
    try {
      await Supabase.instance.client.rpc(
        'admin_update_user_access',
        params: {
          'target_user': userId,
          'next_status': nextStatus.name,
          'reason': reason,
        },
      );
      await refreshModerationUsers();
    } catch (error, stackTrace) {
      debugPrint('Moderation update failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> _hydrateSupabaseWorkspace(
    User user, {
    required OperatorProfile currentProfile,
  }) async {
    if (!AppEnvironment.supabaseEnabled) return;

    final client = Supabase.instance.client;

    try {
      final membershipRows = List<Map<String, dynamic>>.from(
        await client
            .from('chat_members')
            .select('chat_id')
            .eq('user_id', user.id),
      );
      final chatIds = membershipRows
          .map((row) => row['chat_id']?.toString())
          .whereType<String>()
          .toList();

      if (chatIds.isEmpty) {
        state = state.copyWith(
          chats: const [],
          messagesByChat: const {},
          draftsByChat: const {},
          recentContacts: const [],
          suggestedContacts: const [],
          profiles: {...state.profiles, user.id: currentProfile},
        );
        return;
      }

      final chatsRows = List<Map<String, dynamic>>.from(
        await client
            .from('chats')
            .select(
              'id, chat_type, title, saved_owner_id, created_at, updated_at',
            )
            .inFilter('id', chatIds),
      );
      final allMembershipRows = List<Map<String, dynamic>>.from(
        await client
            .from('chat_members')
            .select('chat_id, user_id')
            .inFilter('chat_id', chatIds),
      );
      final pinnedRows = List<Map<String, dynamic>>.from(
        await client
            .from('pinned_chats')
            .select('chat_id')
            .eq('user_id', user.id),
      );
      final messageRows = List<Map<String, dynamic>>.from(
        await client
            .from('messages')
            .select(
              'id, chat_id, sender_id, body, reply_to_message_id, edited_at, deleted_at, created_at',
            )
            .inFilter('chat_id', chatIds)
            .order('created_at'),
      );
      final draftRows = List<Map<String, dynamic>>.from(
        await client
            .from('message_drafts')
            .select('chat_id, draft_body')
            .eq('user_id', user.id),
      );

      final messageIds = messageRows
          .map((row) => row['id']?.toString())
          .whereType<String>()
          .toList();

      final attachmentRows = messageIds.isEmpty
          ? const <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await client
                  .from('attachments')
                  .select(
                    'id, message_id, storage_path, kind, original_filename, size_bytes, metadata, availability_status, expires_at',
                  )
                  .inFilter('message_id', messageIds),
            );
      final reactionRows = messageIds.isEmpty
          ? const <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await client
                  .from('message_reactions')
                  .select('message_id, user_id, emoji')
                  .inFilter('message_id', messageIds),
            );
      final readRows = messageIds.isEmpty
          ? const <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await client
                  .from('message_reads')
                  .select('message_id, user_id')
                  .inFilter('message_id', messageIds),
            );

      final memberIds =
          allMembershipRows
              .map((row) => row['user_id']?.toString())
              .whereType<String>()
              .toSet()
            ..add(user.id);
      final profileRows = List<Map<String, dynamic>>.from(
        await client
            .from('profiles')
            .select('id, username, display_name, bio, presence_status')
            .inFilter('id', memberIds.toList()),
      );
      final presenceRows = List<Map<String, dynamic>>.from(
        await client
            .from('user_presence')
            .select('user_id, status')
            .inFilter('user_id', memberIds.toList()),
      );

      final presenceByUserId = <String, String>{};
      for (final row in presenceRows) {
        final userId = row['user_id']?.toString();
        if (userId == null) continue;
        presenceByUserId[userId] = row['status']?.toString() ?? 'offline';
      }

      final profiles = {...state.profiles};
      for (final row in profileRows) {
        final profile = _profileFromRow(row, presenceByUserId);
        profiles[profile.id] = profile;
      }
      profiles[user.id] = profiles[user.id] ?? currentProfile;

      final memberIdsByChat = <String, List<String>>{};
      for (final row in allMembershipRows) {
        final chatId = row['chat_id']?.toString();
        final userId = row['user_id']?.toString();
        if (chatId == null || userId == null) continue;
        memberIdsByChat.putIfAbsent(chatId, () => <String>[]).add(userId);
      }

      final pinnedChatIds = pinnedRows
          .map((row) => row['chat_id']?.toString())
          .whereType<String>()
          .toSet();

      final reactionsByMessageId = <String, List<ReactionStamp>>{};
      final reactionBuckets = <String, Map<String, Set<String>>>{};
      for (final row in reactionRows) {
        final messageId = row['message_id']?.toString();
        final emoji = row['emoji']?.toString();
        final userId = row['user_id']?.toString();
        if (messageId == null || emoji == null || userId == null) continue;
        final messageBucket = reactionBuckets.putIfAbsent(
          messageId,
          () => <String, Set<String>>{},
        );
        messageBucket.putIfAbsent(emoji, () => <String>{}).add(userId);
      }
      for (final entry in reactionBuckets.entries) {
        reactionsByMessageId[entry.key] = entry.value.entries
            .map(
              (reaction) => ReactionStamp(
                emoji: reaction.key,
                userIds: reaction.value.toList()..sort(),
              ),
            )
            .toList();
      }

      final readReceiptsByMessageId = <String, Set<String>>{};
      for (final row in readRows) {
        final messageId = row['message_id']?.toString();
        final userId = row['user_id']?.toString();
        if (messageId == null || userId == null) continue;
        readReceiptsByMessageId
            .putIfAbsent(messageId, () => <String>{})
            .add(userId);
      }

      final attachmentsByMessageId = <String, AttachmentPayload>{};
      for (final row in attachmentRows) {
        final messageId = row['message_id']?.toString();
        if (messageId == null) continue;
        attachmentsByMessageId[messageId] = _attachmentFromRow(row);
      }

      final messagesByChat = <String, List<MessageEntry>>{};
      final replyTargetByMessageId = <String, String?>{};
      for (final row in messageRows) {
        final chatId = row['chat_id']?.toString();
        final messageId = row['id']?.toString();
        final senderId = row['sender_id']?.toString();
        final createdAt = _parseDateTime(row['created_at']);
        if (chatId == null ||
            messageId == null ||
            senderId == null ||
            createdAt == null) {
          continue;
        }

        final deleted = row['deleted_at'] != null;
        final readReceipts =
            readReceiptsByMessageId[messageId] ?? const <String>{};
        final deliveryState =
            senderId == user.id &&
                readReceipts.any((readerId) => readerId != user.id)
            ? DeliveryState.read
            : senderId == user.id
            ? DeliveryState.sent
            : DeliveryState.sent;

        final message = MessageEntry(
          id: messageId,
          chatId: chatId,
          senderId: senderId,
          body: deleted
              ? 'Message removed by operator.'
              : row['body']?.toString() ?? '',
          sentAt: createdAt,
          deliveryState: deliveryState,
          editedAt: _parseDateTime(row['edited_at']),
          deleted: deleted,
          attachment: attachmentsByMessageId[messageId],
          reactions: reactionsByMessageId[messageId] ?? const [],
        );

        replyTargetByMessageId[messageId] = row['reply_to_message_id']
            ?.toString();
        messagesByChat.putIfAbsent(chatId, () => <MessageEntry>[]).add(message);
      }

      final messageById = <String, MessageEntry>{};
      for (final messages in messagesByChat.values) {
        for (final message in messages) {
          messageById[message.id] = message;
        }
      }

      for (final entry in messagesByChat.entries) {
        entry.value
          ..sort((a, b) => a.sentAt.compareTo(b.sentAt))
          ..setAll(
            0,
            entry.value.map((message) {
              final replyTarget = replyTargetByMessageId[message.id];
              if (replyTarget == null) return message;
              final repliedMessage = messageById[replyTarget];
              return message.copyWith(
                replyPreview: _replyLabel(repliedMessage),
              );
            }),
          );
      }

      final unreadCounts = <String, int>{};
      for (final entry in messagesByChat.entries) {
        unreadCounts[entry.key] = entry.value.where((message) {
          final reads = readReceiptsByMessageId[message.id] ?? const <String>{};
          return message.senderId != user.id && !reads.contains(user.id);
        }).length;
      }

      final chats = chatsRows.map((row) {
        final chatId = row['id']?.toString() ?? '';
        final participants = memberIdsByChat[chatId] ?? const <String>[];
        final isSaved =
            row['chat_type']?.toString() == 'saved' ||
            row['saved_owner_id']?.toString() == user.id;
        final counterpartId = participants.firstWhereOrNull(
          (participantId) => participantId != user.id,
        );
        final counterpart = counterpartId == null
            ? null
            : profiles[counterpartId];
        final messages = messagesByChat[chatId] ?? const <MessageEntry>[];
        final latestMessage = messages.lastOrNull;
        final fallbackTimestamp =
            _parseDateTime(row['updated_at']) ??
            _parseDateTime(row['created_at']) ??
            DateTime.now();

        return ChatThread(
          id: chatId,
          title: isSaved
              ? (row['title']?.toString().trim().isNotEmpty == true
                    ? row['title'].toString().trim()
                    : 'Saved Messages')
              : counterpart?.displayName ??
                    row['title']?.toString().trim().replaceAll(' ', '_') ??
                    'Secure Channel',
          handle: isSaved
              ? profiles[user.id]?.handle ?? currentProfile.handle
              : counterpart?.handle ?? '@secure_link',
          participantIds: participants,
          lastMessagePreview: latestMessage == null
              ? 'No messages yet.'
              : _chatPreviewFor(latestMessage),
          lastActivity: latestMessage?.sentAt ?? fallbackTimestamp,
          unreadCount: unreadCounts[chatId] ?? 0,
          presence: counterpart?.presence ?? OperatorPresence.online,
          pinned: pinnedChatIds.contains(chatId),
          savedMessages: isSaved,
        );
      }).toList();

      final contactProfiles = chats
          .sorted()
          .map((chat) {
            final counterpartId = chat.participantIds.firstWhereOrNull(
              (participantId) => participantId != user.id,
            );
            return counterpartId == null ? null : profiles[counterpartId];
          })
          .whereType<OperatorProfile>()
          .fold<List<OperatorProfile>>(<OperatorProfile>[], (list, profile) {
            final exists = list.any((item) => item.id == profile.id);
            if (!exists) list.add(profile);
            return list;
          });

      final recentContacts = contactProfiles
          .take(4)
          .map((profile) => _contactFromProfile(profile, recent: true))
          .toList();
      final suggestedContacts = contactProfiles
          .skip(4)
          .map(_contactFromProfile)
          .toList();

      final draftsByChat = <String, String>{
        for (final row in draftRows)
          if (row['chat_id'] != null)
            row['chat_id'].toString(): row['draft_body']?.toString() ?? '',
      };

      state = state.copyWith(
        profiles: profiles,
        chats: chats,
        messagesByChat: messagesByChat,
        recentContacts: recentContacts,
        suggestedContacts: suggestedContacts,
        draftsByChat: draftsByChat,
      );
    } catch (error, stackTrace) {
      debugPrint('Supabase workspace hydration failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  OperatorProfile _profileFromRow(
    Map<String, dynamic> row,
    Map<String, String> presenceByUserId,
  ) {
    final id = row['id']?.toString() ?? '';
    final username = row['username']?.toString().trim();
    final displayName = row['display_name']?.toString().trim();
    final bio = row['bio']?.toString().trim();
    final presence =
        presenceByUserId[id] ?? row['presence_status']?.toString() ?? 'offline';

    return OperatorProfile(
      id: id,
      username: username?.isNotEmpty == true ? username! : 'operator',
      displayName: displayName?.isNotEmpty == true
          ? displayName!
          : username?.isNotEmpty == true
          ? username!
          : 'Operator',
      tagline: bio?.isNotEmpty == true
          ? bio!
          : 'Authenticated Supabase operator linked to the StooPeed project.',
      presence: _presenceFromValue(presence),
      storageUsedLabel: '0 GB / 50 GB',
      storagePercent: 0,
    );
  }

  ModeratedUser _moderatedUserFromRow(Map<String, dynamic> row) {
    return ModeratedUser(
      id: row['user_id']?.toString() ?? '',
      username: row['username']?.toString() ?? 'operator',
      displayName:
          row['display_name']?.toString() ??
          row['username']?.toString() ??
          'Operator',
      email: row['email']?.toString() ?? 'unknown@stoopeed.local',
      role: _accountRoleFromValue(row['account_role']?.toString()),
      status: _moderationStatusFromValue(row['approval_status']?.toString()),
      createdAt: _parseDateTime(row['created_at']) ?? DateTime.now(),
      lastSignInAt: _parseDateTime(row['last_sign_in_at']),
      approvedAt: _parseDateTime(row['approved_at']),
      bannedAt: _parseDateTime(row['banned_at']),
      banReason: row['ban_reason']?.toString(),
    );
  }

  ContactSuggestion _contactFromProfile(
    OperatorProfile profile, {
    bool recent = false,
  }) {
    return ContactSuggestion(
      id: profile.id,
      username: profile.username,
      subtitle: profile.tagline,
      mutualCount: 1,
      presence: profile.presence,
      verified: true,
      recent: recent,
    );
  }

  AttachmentPayload _attachmentFromRow(Map<String, dynamic> row) {
    final metadata = row['metadata'] is Map<String, dynamic>
        ? row['metadata'] as Map<String, dynamic>
        : <String, dynamic>{};
    final expiresAt = _parseDateTime(row['expires_at']) ?? DateTime.now();
    final sizeBytes = row['size_bytes'] is int
        ? row['size_bytes'] as int
        : int.tryParse(row['size_bytes']?.toString() ?? '') ?? 0;
    final width = metadata['width']?.toString();
    final height = metadata['height']?.toString();
    final durationSeconds = metadata['duration_seconds']?.toString();

    final details = <String>[
      if (width != null && height != null) '${width}x$height',
      if (durationSeconds != null && durationSeconds.isNotEmpty)
        '${durationSeconds}s',
      metadata['mime_type']?.toString() ??
          row['kind']?.toString() ??
          'original',
    ].join(' // ');

    return AttachmentPayload(
      id: row['id']?.toString() ?? '',
      kind: _attachmentKindFromValue(row['kind']?.toString()),
      fileName: row['original_filename']?.toString() ?? 'attachment',
      fileSizeLabel: _storageLabelForBytes(sizeBytes),
      detailsLabel: details,
      expiresAt: expiresAt,
      storagePath: row['storage_path']?.toString() ?? '',
      unavailable: row['availability_status']?.toString() == 'expired',
    );
  }

  DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  String _storageLabelForBytes(int bytes) {
    if (bytes <= 0) return '0 B';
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

  OperatorPresence _presenceFromValue(String? value) {
    switch (value) {
      case 'online':
        return OperatorPresence.online;
      case 'away':
        return OperatorPresence.away;
      default:
        return OperatorPresence.offline;
    }
  }

  AccountRole _accountRoleFromValue(String? value) {
    switch (value) {
      case 'admin':
        return AccountRole.admin;
      default:
        return AccountRole.member;
    }
  }

  ModerationStatus _moderationStatusFromValue(String? value) {
    switch (value) {
      case 'approved':
        return ModerationStatus.approved;
      case 'banned':
        return ModerationStatus.banned;
      default:
        return ModerationStatus.pending;
    }
  }

  AttachmentKind _attachmentKindFromValue(String? value) {
    switch (value) {
      case 'image':
        return AttachmentKind.image;
      case 'video':
        return AttachmentKind.video;
      default:
        return AttachmentKind.file;
    }
  }

  String _chatPreviewFor(MessageEntry message) {
    if (message.deleted) return 'Message removed.';
    if (message.attachment != null) {
      return '${message.attachment!.fileName} secured for 120h.';
    }
    return message.body.isEmpty ? 'No messages yet.' : message.body;
  }

  String? _replyLabel(MessageEntry? message) {
    if (message == null) return null;
    if (message.attachment != null) return message.attachment!.fileName;
    if (message.deleted) return 'Message removed.';
    return message.body;
  }
}
