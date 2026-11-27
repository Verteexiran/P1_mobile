import 'package:flutter/material.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/ai/ai_controller.dart';
import 'package:test_p1/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AiScreen extends ConsumerStatefulWidget {
  const AiScreen({super.key});

  @override
  _AiScreenState createState() => _AiScreenState();
}

class _AiScreenState extends ConsumerState<AiScreen> {
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    _scroll = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(aiChatControllerProvider);

    return AppScaffold(
      title: l.aiTitle,
      padded: false,
      body: switch (state.gate) {
        AiGate.loading => const _Loading(),
        AiGate.unavailable => EmptyState(
          icon: Icons.auto_awesome_outlined,
          title: l.aiUnavailableTitle,
          message: l.aiUnavailableBody,
        ),
        AiGate.ready => _Chat(
          state: state,
          scroll: _scroll,
          onRetryStatus: () {},
        ),
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 8),
          Text('Loading'),
        ],
      ),
    );
  }
}

class _Chat extends ConsumerWidget {
  const _Chat({
    required this.state,
    required this.scroll,
    required this.onRetryStatus,
  });

  final AiChatState state;
  final ScrollController scroll;
  final VoidCallback onRetryStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: <Widget>[
        Expanded(
          child: _BubbleList(
            state: state,
            scroll: scroll,
          ),
        ),
        _InputBar(
          input: TextEditingController(),
          onSend: () {},
          enabled: state.canSend,
        ),
        _Disclaimer(),
      ],
    );
  }
}

class _BubbleList extends ConsumerWidget {
  const _BubbleList({
    required this.state,
    required this.scroll,
  });

  final AiChatState state;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.all(8),
      itemCount: state.messages.length,
      itemBuilder: (BuildContext context, int index) {
        return _Bubble(
          bubble: state.messages[index],
        );
      },
    );
  }
}

class _Bubble extends ConsumerWidget {
  const _Bubble({
    required this.bubble,
  });

  final AiBubble bubble;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUser = bubble.role == AiBubbleRole.user;
    final Color bgColor = isUser
        ? context.tokens.primarySoft
        : context.tokens.berrySoft;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          bubble.text,
        ),
      ),
    );
  }
}

class _InputBar extends ConsumerWidget {
  const _InputBar({
    required this.input,
    required this.onSend,
    required this.enabled,
  });

  final TextEditingController input;
  final VoidCallback onSend;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatState = ref.watch(aiChatControllerProvider);
    return Container(
      padding: const EdgeInsetsDirectional.only(start: 8, end: 8),
      color: enabled ? context.tokens.primary : context.tokens.disabled,
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: input,
              enabled: enabled,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: context.l10n.aiInputHint,
                fillColor: context.tokens.surfaceSunken,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: context.l10n.aiSend,
            child: IconButton(
              icon: const Icon(Icons.send_outlined),
              color: enabled ? context.tokens.primary : context.tokens.disabled,
              onPressed: chatState.canSend ? onSend : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _Disclaimer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Text(
        l.aiDisclaimer,
        style: AppTypeScale.caption,
      ),
    );
  }
}