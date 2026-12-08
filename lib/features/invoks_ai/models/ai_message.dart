import 'room_search_request.dart';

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
  final bool showRetryAction;
  final bool showFormAction;
  final String? retryText;
  final String? searchSummary;
  final RoomSearchRequest? initialFormRequest;

  const AiMessage({
    required this.id,
    required this.sender,
    required this.text,
    this.type = AiMessageType.text,
    required this.timestamp,
    this.data,
    this.showRetryAction = false,
    this.showFormAction = false,
    this.retryText,
    this.searchSummary,
    this.initialFormRequest,
  });

  bool get isUser => sender == AiSender.user;
  bool get isAssistant => sender == AiSender.assistant;
}
