class SyncOutboxModel {
  const SyncOutboxModel({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.payloadJson,
    this.status = 'pending',
    this.retryCount = 0,
    this.nextRetryAt,
    this.lastError,
    required this.createdAt,
  });

  final String id;
  final String entityType; // 'transaction' | 'product'
  final String entityId;
  final String payloadJson;
  final String status; // 'pending' | 'failed'
  final int retryCount;
  final DateTime? nextRetryAt;
  final String? lastError;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'entity_type': entityType,
        'entity_id': entityId,
        'payload_json': payloadJson,
        'status': status,
        'retry_count': retryCount,
        'next_retry_at': nextRetryAt?.toIso8601String(),
        'last_error': lastError,
        'created_at': createdAt.toIso8601String(),
      };

  factory SyncOutboxModel.fromMap(Map<String, Object?> map) => SyncOutboxModel(
        id: map['id']! as String,
        entityType: map['entity_type']! as String,
        entityId: map['entity_id']! as String,
        payloadJson: map['payload_json']! as String,
        status: (map['status'] as String?) ?? 'pending',
        retryCount: (map['retry_count'] as num?)?.toInt() ?? 0,
        nextRetryAt: map['next_retry_at'] == null
            ? null
            : DateTime.tryParse(map['next_retry_at']! as String),
        lastError: map['last_error'] as String?,
        createdAt: DateTime.parse(map['created_at']! as String),
      );
}
