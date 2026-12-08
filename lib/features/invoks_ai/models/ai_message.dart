enum AiSender { user, assistant }

enum AiMessageType {
  text,
  roomSearchForm,
  roomRecommendationResult,
}

class AiMessage {
  final String id;
  final AiSender sender;
  final String text;
  final AiMessageType type;
  final DateTime timestamp;
  final dynamic data;

  const AiMessage({
    required this.id,
    required this.sender,
    required this.text,
    this.type = AiMessageType.text,
    required this.timestamp,
    this.data,
  });

  bool get isUser => sender == AiSender.user;
  bool get isAssistant => sender == AiSender.assistant;
}
