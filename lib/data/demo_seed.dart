import '../domain/models.dart';

const currentOperatorId = 'operator_self';
const savedMessagesChatId = 'chat_saved';
const primaryDemoChatId = 'chat_kairos';

class DemoSeedData {
  const DemoSeedData({
    required this.profiles,
    required this.chats,
    required this.messagesByChat,
    required this.recentContacts,
    required this.suggestedContacts,
  });

  final Map<String, OperatorProfile> profiles;
  final List<ChatThread> chats;
  final Map<String, List<MessageEntry>> messagesByChat;
  final List<ContactSuggestion> recentContacts;
  final List<ContactSuggestion> suggestedContacts;
}

class DemoSeed {
  static DemoSeedData build() {
    final now = DateTime.now();

    final profiles = <String, OperatorProfile>{
      currentOperatorId: const OperatorProfile(
        id: currentOperatorId,
        username: 'kairos_v3',
        displayName: 'Kairos V3',
        tagline:
            'Private operator node with original-quality transfer authority.',
        presence: OperatorPresence.online,
        storageUsedLabel: '12.4 GB / 50 GB',
        storagePercent: 0.248,
      ),
      'nova_9': const OperatorProfile(
        id: 'nova_9',
        username: 'nova_9',
        displayName: 'Nova 9',
        tagline: 'Zero-latency courier for dark-channel payloads.',
        presence: OperatorPresence.online,
        storageUsedLabel: '4.1 GB / 30 GB',
        storagePercent: 0.136,
      ),
      'ghost_p': const OperatorProfile(
        id: 'ghost_p',
        username: 'ghost_p',
        displayName: 'Ghost P',
        tagline: 'Reads every signal and leaves no heat signature.',
        presence: OperatorPresence.away,
        storageUsedLabel: '8.9 GB / 50 GB',
        storagePercent: 0.178,
      ),
      'lyra_vector': const OperatorProfile(
        id: 'lyra_vector',
        username: 'lyra_vector',
        displayName: 'Lyra Vector',
        tagline: 'Coordinates secure meetings across the lower sectors.',
        presence: OperatorPresence.online,
        storageUsedLabel: '6.3 GB / 40 GB',
        storagePercent: 0.158,
      ),
      'void_walker': const OperatorProfile(
        id: 'void_walker',
        username: 'void_walker',
        displayName: 'Void Walker',
        tagline: 'Offline scout with delayed mirror relays.',
        presence: OperatorPresence.offline,
        storageUsedLabel: '2.1 GB / 20 GB',
        storagePercent: 0.105,
      ),
    };

    final chats = [
      ChatThread(
        id: primaryDemoChatId,
        title: 'KAIROS_V3',
        handle: '@nova_9',
        participantIds: const [currentOperatorId, 'nova_9'],
        lastMessagePreview: 'Surveillance_Clip_A.mp4 secured for 120h.',
        lastActivity: now.subtract(const Duration(minutes: 4)),
        unreadCount: 2,
        presence: OperatorPresence.online,
        pinned: true,
      ),
      ChatThread(
        id: 'chat_lyra',
        title: 'Lyra_Vector',
        handle: '@lyra_vector',
        participantIds: const [currentOperatorId, 'lyra_vector'],
        lastMessagePreview: 'Meeting at the sub-level 4 void sector tonight.',
        lastActivity: now.subtract(const Duration(hours: 2)),
        unreadCount: 0,
        presence: OperatorPresence.online,
        pinned: true,
      ),
      ChatThread(
        id: 'chat_ghost',
        title: 'Ghost_P',
        handle: '@ghost_p',
        participantIds: const [currentOperatorId, 'ghost_p'],
        lastMessagePreview: 'Transmission ended...',
        lastActivity: now.subtract(const Duration(days: 1, hours: 2)),
        unreadCount: 1,
        presence: OperatorPresence.away,
        pinned: true,
      ),
      ChatThread(
        id: savedMessagesChatId,
        title: 'Saved Messages',
        handle: '@kairos_v3',
        participantIds: const [currentOperatorId],
        lastMessagePreview: 'Reference packet archived locally.',
        lastActivity: now.subtract(const Duration(minutes: 55)),
        unreadCount: 0,
        presence: OperatorPresence.online,
        savedMessages: true,
      ),
      ChatThread(
        id: 'chat_void',
        title: 'Void_Walker',
        handle: '@void_walker',
        participantIds: const [currentOperatorId, 'void_walker'],
        lastMessagePreview: 'Handshake pending...',
        lastActivity: now.subtract(const Duration(days: 2, hours: 6)),
        unreadCount: 0,
        presence: OperatorPresence.offline,
      ),
    ];

    final messagesByChat = <String, List<MessageEntry>>{
      primaryDemoChatId: [
        MessageEntry(
          id: 'msg_1',
          chatId: primaryDemoChatId,
          senderId: 'nova_9',
          body:
              'The encryption keys have been rotated. Please confirm receipt of the payload.',
          sentAt: now.subtract(const Duration(minutes: 18)),
          deliveryState: DeliveryState.sent,
        ),
        MessageEntry(
          id: 'msg_2',
          chatId: primaryDemoChatId,
          senderId: currentOperatorId,
          body: 'Confirmed. Monitoring the uplink for the signature.',
          sentAt: now.subtract(const Duration(minutes: 17)),
          deliveryState: DeliveryState.read,
        ),
        MessageEntry(
          id: 'msg_3',
          chatId: primaryDemoChatId,
          senderId: currentOperatorId,
          body: 'Original image packet attached.',
          sentAt: now.subtract(const Duration(minutes: 15)),
          deliveryState: DeliveryState.read,
          attachment: AttachmentPayload(
            id: 'att_1',
            kind: AttachmentKind.image,
            fileName: 'obsidian_city_grid.raw',
            fileSizeLabel: '48.2 MB',
            detailsLabel: 'RAW // 4K // original',
            expiresAt: now.add(const Duration(days: 2, hours: 4)),
            storagePath: 'attachments/chat_kairos/obsidian_city_grid.raw',
          ),
          reactions: const [
            ReactionStamp(emoji: '⚡', userIds: ['nova_9']),
          ],
        ),
        MessageEntry(
          id: 'msg_4',
          chatId: primaryDemoChatId,
          senderId: 'nova_9',
          body:
              'Surveillance clip pulled from sector 7. No transcoding applied.',
          sentAt: now.subtract(const Duration(minutes: 11)),
          deliveryState: DeliveryState.sent,
          attachment: AttachmentPayload(
            id: 'att_2',
            kind: AttachmentKind.video,
            fileName: 'Surveillance_Clip_A.mp4',
            fileSizeLabel: '12.4 MB',
            detailsLabel: '1080p // 0:42 // original',
            expiresAt: now.add(const Duration(days: 5)),
            storagePath: 'attachments/chat_kairos/Surveillance_Clip_A.mp4',
          ),
        ),
        MessageEntry(
          id: 'msg_5',
          chatId: primaryDemoChatId,
          senderId: 'nova_9',
          body: 'The manifest expires within the next cycle.',
          sentAt: now.subtract(const Duration(minutes: 8)),
          deliveryState: DeliveryState.sent,
          attachment: AttachmentPayload(
            id: 'att_3',
            kind: AttachmentKind.file,
            fileName: 'manifest_v3_encrypted.pdf',
            fileSizeLabel: '4.2 MB',
            detailsLabel: 'PDF // checksum retained',
            expiresAt: now.add(const Duration(hours: 18)),
            storagePath: 'attachments/chat_kairos/manifest_v3_encrypted.pdf',
          ),
        ),
      ],
      'chat_lyra': [
        MessageEntry(
          id: 'msg_lyra_1',
          chatId: 'chat_lyra',
          senderId: 'lyra_vector',
          body: 'Meeting at the sub-level 4 void sector tonight.',
          sentAt: now.subtract(const Duration(hours: 2)),
          deliveryState: DeliveryState.sent,
        ),
      ],
      'chat_ghost': [
        MessageEntry(
          id: 'msg_ghost_1',
          chatId: 'chat_ghost',
          senderId: 'ghost_p',
          body: 'Transmission ended...',
          sentAt: now.subtract(const Duration(days: 1, hours: 2)),
          deliveryState: DeliveryState.sent,
        ),
      ],
      savedMessagesChatId: [
        MessageEntry(
          id: 'msg_saved_1',
          chatId: savedMessagesChatId,
          senderId: currentOperatorId,
          body: 'Reference packet archived locally.',
          sentAt: now.subtract(const Duration(hours: 1)),
          deliveryState: DeliveryState.read,
          attachment: AttachmentPayload(
            id: 'att_saved_1',
            kind: AttachmentKind.file,
            fileName: 'stoopeed_manifest_v1.pdf',
            fileSizeLabel: '1.6 MB',
            detailsLabel: 'Spec // local cache',
            expiresAt: now.subtract(const Duration(hours: 12)),
            storagePath: 'attachments/saved/stoopeed_manifest_v1.pdf',
            unavailable: true,
          ),
        ),
      ],
      'chat_void': [
        MessageEntry(
          id: 'msg_void_1',
          chatId: 'chat_void',
          senderId: 'void_walker',
          body: 'Handshake pending...',
          sentAt: now.subtract(const Duration(days: 2, hours: 6)),
          deliveryState: DeliveryState.sent,
        ),
      ],
    };

    final recentContacts = [
      const ContactSuggestion(
        id: 'nova_9',
        username: 'nova_9',
        subtitle: 'Encrypted',
        mutualCount: 9,
        presence: OperatorPresence.online,
        verified: true,
        recent: true,
      ),
      const ContactSuggestion(
        id: 'void_walker',
        username: 'void_walker',
        subtitle: 'Last seen 2m',
        mutualCount: 4,
        presence: OperatorPresence.offline,
        recent: true,
      ),
      const ContactSuggestion(
        id: 'lyra_vector',
        username: 'lyra_vector',
        subtitle: 'Secure channel',
        mutualCount: 12,
        presence: OperatorPresence.online,
        recent: true,
      ),
      const ContactSuggestion(
        id: 'ghost_p',
        username: 'ghost_p',
        subtitle: 'Standby relay',
        mutualCount: 7,
        presence: OperatorPresence.away,
        recent: true,
      ),
    ];

    final suggestedContacts = [
      const ContactSuggestion(
        id: 'neural_link_07',
        username: 'neural_link_07',
        subtitle: 'Secure connection',
        mutualCount: 14,
        presence: OperatorPresence.online,
        verified: true,
      ),
      const ContactSuggestion(
        id: 'ghost_shell',
        username: 'ghost_shell',
        subtitle: 'Offline',
        mutualCount: 3,
        presence: OperatorPresence.offline,
      ),
      const ContactSuggestion(
        id: 'verified_oracle',
        username: 'verified_oracle',
        subtitle: 'Network guardian',
        mutualCount: 22,
        presence: OperatorPresence.online,
        verified: true,
      ),
    ];

    return DemoSeedData(
      profiles: profiles,
      chats: chats,
      messagesByChat: messagesByChat,
      recentContacts: recentContacts,
      suggestedContacts: suggestedContacts,
    );
  }
}
