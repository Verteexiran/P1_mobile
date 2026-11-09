import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

import '_ai_welcome.dart';
import '_conversation_history.dart';
import '_message_list.dart';
import '_input_bar.dart';
import '_disclaimer.dart';

import 'ai_controller.dart';

/// F08 AI Assistant screen: purple-themed chat interface.
/// Distinct purple identity using #8172D2 and #E9E5FA, consistent with the
/// warm minimal design system. Preserves all existing AI APIs, providers,
/// message models, history, and chat behavior.
class AiScreen extends ConsumerWidget {
  const AiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    final AppThemeTokens tokens = context.tokens;
    final AiChatState st = ref.watch(aiChatControllerProvider);

    return Scaffold(
      backgroundColor: tokens.background,
      body: CustomScrollView(
        slivers: [
          // --- AI Welcome Area (purple hero) ---
          SliverToBoxAdapter(
            child: _AiWelcome(),
          ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 32),
          ),

          // --- Conversation History ---
          SliverToBoxAdapter(
            child: _ConversationHistory(),
          ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 32),
          ),

          // --- Message Bubbles ---
          SliverExpand(
            floatHeaderObjects: true,
            child: _MessageList(scroll: ScrollController()),
          ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 1),
          ),

          // --- Input Bar ---
          _InputBar(),

          // --- Fixed disclaimer under chat ---
          SliverPersistentFooter(
            child: _Disclaimer(),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/ai/ai_controller.dart';
import 'package:test_p1/l10n/l10n.dart';

/// F08 AI tab: status gate first, then the backend-contract chat.
///
/// Uses only `GET /ai/status` and `POST /ai/messages` (no AI SDK, no
/// model download). Assistant bubbles use the Berry soft tint, user
/// bubbles the Sky soft tint. The fixed note under the chat says the
/// assistant gives general information and is not a doctor — never a
/// diagnosis banner.
class AiScreen extends ConsumerStatefulWidget {
  const AiScreen({super.key});

  @override
  ConsumerState<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends ConsumerState<AiScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(aiChatControllerProvider.notifier).loadStatus();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final AiChatState st = ref.watch(aiChatControllerProvider);
    final AiChatController ctrl = ref.read(aiChatControllerProvider.notifier);

    return AppScaffold(
      title: l.aiTitle,
      padded: false,
      body: switch (st.gate) {
        AiGate.loading => _Loading(l: l),
        AiGate.unavailable => EmptyState(
          icon: Icons.auto_awesome_outlined,
          title: l.aiUnavailableTitle,
          message: l.aiUnavailableBody,
        ),
        AiGate.ready => _Chat(
          l: l,
          state: st,
          input: _input,
          scroll: _scroll,
          onSend: () {
            final String text = _input.text;
            _input.clear();
            ctrl.send(text).then((_) => _jumpToEnd());
          },
          onRetryStatus: ctrl.loadStatus,
          onClearError: ctrl.clearError,
        ),
      },
    );
  }

  void _jumpToEnd() {
    if (!_scroll.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }
}

/// Status probe in flight.
class _Loading extends StatelessWidget {
  const _Loading({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l.aiLoading, style: AppTypeScale.small),
        ],
      ),
    );
  }
}

/// The chat itself: bubbles, inline error, input bar, fixed note.
class _Chat extends StatelessWidget {
  const _Chat({
    required this.l,
    required this.state,
    required this.input,
    required this.scroll,
    required this.onSend,
    required this.onRetryStatus,
    required this.onClearError,
  });

  final AppLocalizations l;
  final AiChatState state;
  final TextEditingController input;
  final ScrollController scroll;
  final VoidCallback onSend;
  final VoidCallback onRetryStatus;
  final VoidCallback onClearError;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Expanded(
          child: state.messages.isEmpty
              ? _EmptyChat(l: l)
              : ListView.builder(
                  controller: scroll,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageHorizontal,
                    vertical: AppSpacing.md,
                  ),
                  itemCount: state.messages.length + (state.sending ? 1 : 0),
                  itemBuilder: (BuildContext ctx, int i) {
                    if (i >= state.messages.length) return _TypingRow(l: l);
                    return _Bubble(bubble: state.messages[i]);
                  },
                ),
        ),
        if (state.errorCode != null || state.tooLong || state.offline)
          _InlineNote(
            l: l,
            state: state,
            onRetryStatus: onRetryStatus,
            onClearError: onClearError,
          ),
        if (state.quotaExhausted) _QuotaBanner(l: l),
        _InputBar(
          l: l,
          input: input,
          enabled: state.canSend,
          sending: state.sending,
          onSend: onSend,
        ),
        _Disclaimer(l: l),
      ],
    );
  }
}

/// Shown before the first message: an inviting, non-medical hint.
class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: context.tokens.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_outlined,
                size: 40,
                color: context.tokens.textSubtle,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l.aiEmptyTitle,
              textAlign: TextAlign.center,
              style: AppTypeScale.h3.copyWith(color: context.tokens.text),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l.aiEmptyBody,
              textAlign: TextAlign.center,
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textSubtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One message bubble. Assistant is Berry soft, user is Sky soft.
/// Icon plus color, never color only.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.bubble});

  final AiBubble bubble;

  @override
  Widget build(BuildContext context) {
    final bool isUser = bubble.role == AiBubbleRole.user;
    return Align(
      alignment: isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsetsDirectional.only(
          top: AppSpacing.sm,
          bottom: AppSpacing.sm,
        ),
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isUser ? context.tokens.primarySoft : context.tokens.berrySoft,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(
            color: isUser ? context.tokens.primary : context.tokens.berry,
            width: AppSizes.borderWidth,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              isUser ? Icons.person_outline : Icons.auto_awesome_outlined,
              size: 20,
              color: isUser ? context.tokens.primary : context.tokens.berry,
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                bubble.text,
                style: AppTypeScale.small.copyWith(color: context.tokens.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sending indicator: spinner plus a Farsi sentence.
class _TypingRow extends StatelessWidget {
  const _TypingRow({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsetsDirectional.only(
          top: AppSpacing.sm,
          bottom: AppSpacing.sm,
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: context.tokens.berrySoft,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(
            color: context.tokens.berry,
            width: AppSizes.borderWidth,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                l.aiTyping,
                style: AppTypeScale.small.copyWith(color: context.tokens.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inline problems above the input: mapped Farsi, never raw backend text.
class _InlineNote extends StatelessWidget {
  const _InlineNote({
    required this.l,
    required this.state,
    required this.onRetryStatus,
    required this.onClearError,
  });

  final AppLocalizations l;
  final AiChatState state;
  final VoidCallback onRetryStatus;
  final VoidCallback onClearError;

  @override
  Widget build(BuildContext context) {
    if (state.tooLong) {
      return _pad(
        FriendlyError(
          title: l.errorTitle,
          message: l.aiTooLong,
          onRetry: onClearError,
          retryLabel: l.errorRetry,
        ),
      );
    }
    if (state.offline && state.errorCode == null) {
      return _pad(
        FriendlyError(
          title: l.errorTitle,
          message: l.errorOffline,
          onRetry: onRetryStatus,
          retryLabel: l.errorRetry,
        ),
      );
    }
    final String? code = state.errorCode;
    if (code == null) return const SizedBox.shrink();
    final bool isStatus = state.gate == AiGate.loading;
    return _pad(
      FriendlyError(
        title: isStatus ? l.aiStatusFailedTitle : l.errorTitle,
        message: _messageFor(l, code),
        onRetry: isStatus ? onRetryStatus : onClearError,
        retryLabel: l.errorRetry,
      ),
    );
  }

  Widget _pad(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
        vertical: AppSpacing.sm,
      ),
      child: child,
    );
  }

  String _messageFor(AppLocalizations l, String code) {
    if (code == AppErrorCode.notFound) return l.aiConversationReset;
    return switch (code) {
      AppErrorCode.network => l.errorNetwork,
      AppErrorCode.timeout => l.errorTimeout,
      AppErrorCode.offline => l.errorOffline,
      AppErrorCode.validationError => l.errorValidation,
      AppErrorCode.unauthorized => l.errorUnauthorized,
      AppErrorCode.forbidden => l.errorForbidden,
      AppErrorCode.conflict => l.errorConflict,
      AppErrorCode.rateLimited => l.errorRateLimited,
      AppErrorCode.internalError => l.errorServer,
      _ => l.errorUnknown,
    };
  }
}

/// Daily-quota banner: icon plus text, input stays disabled underneath.
class _QuotaBanner extends StatelessWidget {
  const _QuotaBanner({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
        vertical: AppSpacing.sm,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(
          color: context.tokens.outlineStrong,
          width: AppSizes.borderWidth,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.hourglass_bottom_outlined,
            color: context.tokens.textMuted,
            size: 24,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l.aiQuotaTitle,
                  style: AppTypeScale.smallMedium.copyWith(
                    color: context.tokens.text,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l.aiQuotaBody,
                  style: AppTypeScale.small.copyWith(
                    color: context.tokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Input bar: text field plus a 56 px send button. Disabled while
/// sending or quota-blocked.
class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.l,
    required this.input,
    required this.enabled,
    required this.sending,
    required this.onSend,
  });

  final AppLocalizations l;
  final TextEditingController input;
  final bool enabled;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.pageHorizontal,
          end: AppSpacing.pageHorizontal,
          top: AppSpacing.sm,
          bottom: AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: input,
                enabled: enabled,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) {
                  if (enabled && !sending) onSend();
                },
                style: AppTypeScale.small.copyWith(
                  color: enabled
                      ? context.tokens.text
                      : context.tokens.disabled,
                ),
                cursorColor: context.tokens.primary,
                decoration: InputDecoration(
                  hintText: l.aiInputHint,
                  filled: true,
                  fillColor: context.tokens.surfaceSunken,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              width: AppSizes.minTapTarget,
              height: AppSizes.minTapTarget,
              child: Material(
                color: enabled && !sending
                    ? context.tokens.primary
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.button),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: enabled && !sending ? onSend : null,
                  child: Tooltip(
                    message: l.aiSend,
                    child: Center(
                      child: sending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              Icons.send_outlined,
                              size: 24,
                              color: enabled
                                  ? context.tokens.background
                                  : context.tokens.disabled,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fixed note under the chat: general information, not a doctor.
/// Plain caption text — never a diagnosis banner.
class _Disclaimer extends StatelessWidget {
  const _Disclaimer({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.pageHorizontal,
          end: AppSpacing.pageHorizontal,
          bottom: AppSpacing.md,
        ),
        child: Text(
          l.aiDisclaimer,
          textAlign: TextAlign.center,
          style: AppTypeScale.caption,
        ),
      ),
    );
  }
}

/// Input bar: text field plus a 56 px send button.
