import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../models/ai_message.dart';
import '../../models/room_recommendation.dart';
import '../../repositories/invoks_ai_repository.dart';
import '../../viewmodels/invoks_ai_controller.dart';
import '../widgets/ai_chat_bubble.dart';
import '../widgets/ai_chat_input.dart';
import '../widgets/ai_header.dart';
import '../widgets/ai_typing_indicator.dart';
import '../widgets/room_recommendation_card.dart';
import '../widgets/room_search_form.dart';

class InvoksAiPage extends StatefulWidget {
  const InvoksAiPage({
    super.key,
    this.controller,
    this.repository,
  });

  final InvoksAiController? controller;
  final InvoksAiRepository? repository;

  @override
  State<InvoksAiPage> createState() => _InvoksAiPageState();
}

class _InvoksAiPageState extends State<InvoksAiPage> {
  late final InvoksAiController _controller;
  late final bool _ownsController;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        InvoksAiController(repository: widget.repository);
    _controller.addListener(_onControllerUpdate);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerUpdate);
    if (_ownsController) {
      _controller.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _onControllerUpdate() {
    if (!mounted) return;
    setState(() {});
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final messages = _controller.messages;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AiHeader(),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                itemCount: messages.length + (_controller.isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == messages.length && _controller.isLoading) {
                    return const Align(
                      alignment: Alignment.centerLeft,
                      child: AiTypingIndicator(),
                    );
                  }

                  final message = messages[index];

                  if (message.type == AiMessageType.roomSearchForm) {
                    return RoomSearchForm(
                      initialRequest: message.initialFormRequest,
                      onSubmit: (req) => _controller.submitSearchRequest(req),
                    );
                  }

                  if (message.type == AiMessageType.roomRecommendationResult) {
                    final recs = (message.data as List<AiRoomRecommendation>?) ?? [];
                    return RoomRecommendationCard(
                      recommendations: recs,
                      searchSummary: message.searchSummary,
                      onAdjustNeeds: () => _controller.showSearchFormAgain(),
                    );
                  }

                  return AiChatBubble(
                    message: message,
                    onRetry: message.showRetryAction
                        ? () => _controller.retryLastTextMessage(message.retryText)
                        : null,
                    onOpenForm: message.showFormAction
                        ? () => _controller.showSearchFormAgain()
                        : null,
                  );
                },
              ),
            ),

            AiChatInput(
              enabled: !_controller.isLoading && !_controller.isTextInputDisabled,
              suggestions: _controller.suggestionChips,
              onSuggestionTap: (text) => _controller.sendUserMessage(text),
              onOpenForm: () => _controller.showSearchFormAgain(),
              onSend: (text) => _controller.sendUserMessage(text),
            ),
          ],
        ),
      ),
    );
  }
}
