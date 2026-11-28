import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/ai/ai_controller.dart';
import 'package:test_p1/l10n/l10n.dart';

class AiScreen extends ConsumerStatefulWidget {
  const AiScreen({super.key});

  @override
  ConsumerState<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends ConsumerState<AiScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _input = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(aiChatControllerProvider.notifier).loadStatus();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    await ref.read(aiChatControllerProvider.notifier).send(_input.text);
    if (!mounted) return;
    if (!ref.read(aiChatControllerProvider).tooLong) {
      _input.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final AiChatState state = ref.watch(aiChatControllerProvider);

    ref.listen<AiChatState>(aiChatControllerProvider, (
      AiChatState? previous,
      AiChatState next,
    ) {
      if (previous == null || next.messages.length != previous.messages.length) {
        _scrollToEnd();
      }
    });

    return AppScaffold(
      title: l.aiTitle,
      padded: false,
      body: switch (state.gate) {
        AiGate.loading => const Center(child: CircularProgressIndicator()),
        AiGate.unavailable => EmptyState(
          icon: Icons.auto_awesome_outlined,
          title: l.aiUnavailableTitle,
          message: l.aiUnavailableBody,
        ),
        AiGate.failed => EmptyState(
          icon: Icons.error_outline,
          title: l.aiStatusFailedTitle,
          message: state.offline ? l.errorNetwork : l.errorServer,
          action: AppButton(
            label: l.errorRetry,
            onPressed: () =>
                ref.read(aiChatControllerProvider.notifier).loadStatus(),
          ),
        ),
        AiGate.ready => Column(
          children: <Widget>[
            Expanded(
              child: _BubbleList(messages: state.messages, scroll: _scroll),
            ),
            if (state.quotaExhausted)
              _Notice(title: l.aiQuotaTitle, body: l.aiQuotaBody)
            else if (state.offline)
              _Notice(body: l.errorNetwork)
            else if (state.errorCode != null)
              _Notice(body: l.errorServer),
            _InputBar(
              controller: _input,
              enabled: state.canSend,
              onSend: () => _send(),
            ),
            _Disclaimer(text: l.aiDisclaimer),
          ],
        ),
      },
    );
  }
}

class _BubbleList extends StatelessWidget {
  const _BubbleList({required this.messages, required this.scroll});

  final List<AiBubble> messages;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.all(8),
      itemCount: messages.length,
      itemBuilder: (BuildContext context, int index) =>
          _Bubble(bubble: messages[index]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.bubble});

  final AiBubble bubble;

  @override
  Widget build(BuildContext context) {
    final bool isUser = bubble.role == AiBubbleRole.user;
    final AppThemeTokens t = context.tokens;
    return Align(
      alignment: isUser ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isUser ? t.primarySoft : t.berrySoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(bubble.text, style: AppTypeScale.body.copyWith(color: t.text)),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({this.title, required this.body});

  final String? title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens t = context.tokens;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.warningSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (title != null)
            Text(
              title!,
              style: AppTypeScale.bodyMedium.copyWith(
                color: t.text,
                fontWeight: FontWeight.w700,
              ),
            ),
          Text(body, style: AppTypeScale.bodyMedium.copyWith(color: t.text)),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final AppThemeTokens t = context.tokens;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(hintText: l.aiInputHint),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: l.aiSend,
            child: IconButton(
              icon: const Icon(Icons.send_outlined),
              color: enabled ? t.primary : t.disabled,
              onPressed: enabled ? onSend : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8, bottom: 8),
      child: Text(text, style: AppTypeScale.caption),
    );
  }
}