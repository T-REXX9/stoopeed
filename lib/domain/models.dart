import 'package:collection/collection.dart';

enum AppTab { chats, contacts, saved, profile, about }

enum DeliveryState { sending, sent, delivered, seen, failed }

enum AttachmentKind { image, video, file }

enum OperatorPresence { online, away, offline }

enum AccountRole { member, admin }

enum ModerationStatus { pending, approved, banned }

class OperatorProfile {
  const OperatorProfile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.tagline,
    required this.presence,
    this.lastSeenAt,
    required this.storageUsedLabel,
    required this.storagePercent,
  });

  final String id;
  final String username;
  final String displayName;
  final String tagline;
  final OperatorPresence presence;
  final DateTime? lastSeenAt;
  final String storageUsedLabel;
  final double storagePercent;

  String get handle => '@$username';

  OperatorProfile copyWith({
    String? id,
    String? username,
    String? displayName,
    String? tagline,
    OperatorPresence? presence,
    DateTime? lastSeenAt,
    String? storageUsedLabel,
    double? storagePercent,
  }) {
    return OperatorProfile(
      id: id ?? this.id,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      tagline: tagline ?? this.tagline,
      presence: presence ?? this.presence,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      storageUsedLabel: storageUsedLabel ?? this.storageUsedLabel,
      storagePercent: storagePercent ?? this.storagePercent,
    );
  }
}

class ContactSuggestion {
  const ContactSuggestion({
    required this.id,
    required this.username,
    required this.subtitle,
    required this.mutualCount,
    required this.presence,
    this.verified = false,
    this.recent = false,
  });

  final String id;
  final String username;
  final String subtitle;
  final int mutualCount;
  final OperatorPresence presence;
  final bool verified;
  final bool recent;
}

class ReactionStamp {
  const ReactionStamp({required this.emoji, required this.userIds});

  final String emoji;
  final List<String> userIds;

  int get total => userIds.length;

  bool hasUser(String userId) => userIds.contains(userId);

  ReactionStamp copyWith({String? emoji, List<String>? userIds}) {
    return ReactionStamp(
      emoji: emoji ?? this.emoji,
      userIds: userIds ?? this.userIds,
    );
  }
}

class AttachmentPayload {
  const AttachmentPayload({
    required this.id,
    required this.kind,
    required this.fileName,
    required this.fileSizeLabel,
    required this.detailsLabel,
    required this.expiresAt,
    required this.storagePath,
    this.bucketName = 'attachments-private',
    this.mimeType = 'application/octet-stream',
    this.localSourcePath,
    this.localDownloadedPath,
    this.uploadProgress,
    this.downloadProgress,
    this.unavailable = false,
    this.uploadFailed = false,
    this.downloadFailed = false,
    this.transferError = '',
  });

  final String id;
  final AttachmentKind kind;
  final String fileName;
  final String fileSizeLabel;
  final String detailsLabel;
  final DateTime expiresAt;
  final String storagePath;
  final String bucketName;
  final String mimeType;
  final String? localSourcePath;
  final String? localDownloadedPath;
  final double? uploadProgress;
  final double? downloadProgress;
  final bool unavailable;
  final bool uploadFailed;
  final bool downloadFailed;
  final String transferError;

  bool get isExpired => unavailable || expiresAt.isBefore(DateTime.now());
  bool get hasTransferFailure => uploadFailed || downloadFailed;

  bool get isExpiringSoon =>
      !isExpired &&
      expiresAt.isBefore(DateTime.now().add(const Duration(hours: 30)));

  AttachmentPayload copyWith({
    String? id,
    AttachmentKind? kind,
    String? fileName,
    String? fileSizeLabel,
    String? detailsLabel,
    DateTime? expiresAt,
    String? storagePath,
    String? bucketName,
    String? mimeType,
    String? localSourcePath,
    String? localDownloadedPath,
    double? uploadProgress,
    double? downloadProgress,
    bool? unavailable,
    bool? uploadFailed,
    bool? downloadFailed,
    String? transferError,
  }) {
    return AttachmentPayload(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      fileName: fileName ?? this.fileName,
      fileSizeLabel: fileSizeLabel ?? this.fileSizeLabel,
      detailsLabel: detailsLabel ?? this.detailsLabel,
      expiresAt: expiresAt ?? this.expiresAt,
      storagePath: storagePath ?? this.storagePath,
      bucketName: bucketName ?? this.bucketName,
      mimeType: mimeType ?? this.mimeType,
      localSourcePath: localSourcePath ?? this.localSourcePath,
      localDownloadedPath: localDownloadedPath ?? this.localDownloadedPath,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      unavailable: unavailable ?? this.unavailable,
      uploadFailed: uploadFailed ?? this.uploadFailed,
      downloadFailed: downloadFailed ?? this.downloadFailed,
      transferError: transferError ?? this.transferError,
    );
  }
}

class MessageEntry {
  const MessageEntry({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.body,
    required this.sentAt,
    required this.deliveryState,
    this.replyPreview,
    this.editedAt,
    this.deleted = false,
    this.attachment,
    this.reactions = const [],
  });

  final String id;
  final String chatId;
  final String senderId;
  final String body;
  final DateTime sentAt;
  final DeliveryState deliveryState;
  final String? replyPreview;
  final DateTime? editedAt;
  final bool deleted;
  final AttachmentPayload? attachment;
  final List<ReactionStamp> reactions;

  bool isOutgoing(String currentUserId) => senderId == currentUserId;

  MessageEntry copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? body,
    DateTime? sentAt,
    DeliveryState? deliveryState,
    String? replyPreview,
    DateTime? editedAt,
    bool? deleted,
    AttachmentPayload? attachment,
    List<ReactionStamp>? reactions,
  }) {
    return MessageEntry(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      body: body ?? this.body,
      sentAt: sentAt ?? this.sentAt,
      deliveryState: deliveryState ?? this.deliveryState,
      replyPreview: replyPreview ?? this.replyPreview,
      editedAt: editedAt ?? this.editedAt,
      deleted: deleted ?? this.deleted,
      attachment: attachment ?? this.attachment,
      reactions: reactions ?? this.reactions,
    );
  }
}

class ChatThread {
  const ChatThread({
    required this.id,
    required this.title,
    required this.handle,
    required this.participantIds,
    required this.lastMessagePreview,
    required this.lastActivity,
    required this.unreadCount,
    required this.presence,
    this.pinned = false,
    this.savedMessages = false,
    this.typing = false,
  });

  final String id;
  final String title;
  final String handle;
  final List<String> participantIds;
  final String lastMessagePreview;
  final DateTime lastActivity;
  final int unreadCount;
  final OperatorPresence presence;
  final bool pinned;
  final bool savedMessages;
  final bool typing;

  ChatThread copyWith({
    String? id,
    String? title,
    String? handle,
    List<String>? participantIds,
    String? lastMessagePreview,
    DateTime? lastActivity,
    int? unreadCount,
    OperatorPresence? presence,
    bool? pinned,
    bool? savedMessages,
    bool? typing,
  }) {
    return ChatThread(
      id: id ?? this.id,
      title: title ?? this.title,
      handle: handle ?? this.handle,
      participantIds: participantIds ?? this.participantIds,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastActivity: lastActivity ?? this.lastActivity,
      unreadCount: unreadCount ?? this.unreadCount,
      presence: presence ?? this.presence,
      pinned: pinned ?? this.pinned,
      savedMessages: savedMessages ?? this.savedMessages,
      typing: typing ?? this.typing,
    );
  }
}

class ModeratedUser {
  const ModeratedUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.email,
    required this.role,
    required this.status,
    required this.createdAt,
    this.lastSignInAt,
    this.approvedAt,
    this.bannedAt,
    this.banReason,
  });

  final String id;
  final String username;
  final String displayName;
  final String email;
  final AccountRole role;
  final ModerationStatus status;
  final DateTime createdAt;
  final DateTime? lastSignInAt;
  final DateTime? approvedAt;
  final DateTime? bannedAt;
  final String? banReason;

  String get handle => '@$username';

  ModeratedUser copyWith({
    String? id,
    String? username,
    String? displayName,
    String? email,
    AccountRole? role,
    ModerationStatus? status,
    DateTime? createdAt,
    DateTime? lastSignInAt,
    DateTime? approvedAt,
    DateTime? bannedAt,
    String? banReason,
  }) {
    return ModeratedUser(
      id: id ?? this.id,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      role: role ?? this.role,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      lastSignInAt: lastSignInAt ?? this.lastSignInAt,
      approvedAt: approvedAt ?? this.approvedAt,
      bannedAt: bannedAt ?? this.bannedAt,
      banReason: banReason ?? this.banReason,
    );
  }
}

extension ChatThreadListX on List<ChatThread> {
  List<ChatThread> sorted() {
    final pinnedChats = where((chat) => chat.pinned).toList()
      ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
    final standardChats = where((chat) => !chat.pinned).toList()
      ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
    return [...pinnedChats, ...standardChats];
  }
}

extension MessageEntryListX on List<MessageEntry> {
  MessageEntry? byId(String id) =>
      firstWhereOrNull((message) => message.id == id);
}
