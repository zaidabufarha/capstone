import 'dart:typed_data';

import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import '../../domain/chat.dart';
import '../../domain/failure.dart';
import '../form_widgets.dart';
import '../labels.dart';
import '../widgets.dart';

/// A task's chat. Without [send] it is read-only, as for admins and ended tasks.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.title,
    required this.load,
    required this.image,
    this.send,
    this.senders,
    this.taskId,
  });

  /// The task whose chat is on screen, so its messages don't pop up on top.
  static String? showing;

  final String title;
  final Future<List<ChatMessage>> Function() load;
  final Future<Uint8List> Function(String imageId) image;
  final Future<void> Function({String? text, Uint8List? photo})? send;

  /// Names for both sides, for someone who is neither.
  final ({String mine, String other})? senders;
  final String? taskId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  List<ChatMessage>? _messages;
  var _offline = false;
  var _sending = false;

  @override
  void initState() {
    super.initState();
    ChatScreen.showing = widget.taskId;
  }

  @override
  void dispose() {
    if (ChatScreen.showing == widget.taskId) ChatScreen.showing = null;
    _text.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final messages = await widget.load();
      if (!mounted) return;
      setState(() {
        _messages = messages;
        _offline = false;
      });
    } on Failure {
      if (mounted) setState(() => _offline = true);
    }
  }

  Future<void> _send({String? text, Uint8List? photo}) async {
    setState(() => _sending = true);
    try {
      await widget.send!(text: text, photo: photo);
      if (text != null) _text.clear();
      await _refresh();
    } on Failure catch (failure) {
      if (mounted) context.showError(failure.code);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final messages = _messages;
    final colors = Theme.of(context).colorScheme;

    return Poller(
      onTick: _refresh,
      every: const Duration(seconds: 3),
      child: Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Column(
          children: [
            if (_offline) const OfflineBar(),
            Expanded(
              child: switch (messages) {
                null => const Center(child: CircularProgressIndicator()),
                [] => Center(
                  child: EmptyHint(Icons.chat_bubble_outline, l10n.noMessages),
                ),
                _ => ListView(
                  // Newest at the bottom, where the list starts.
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final m in messages.reversed)
                      Align(
                        alignment: m.mine
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(10),
                          constraints: const BoxConstraints(maxWidth: 280),
                          decoration: BoxDecoration(
                            color: m.mine
                                ? colors.primaryContainer
                                : colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 4,
                            children: [
                              if (widget.senders case final names?)
                                Text(
                                  m.mine ? names.mine : names.other,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              if (m.imageId case final id?)
                                StoredPhoto(
                                  key: ValueKey(id),
                                  load: () => widget.image(id),
                                  size: 200,
                                ),
                              if (m.text case final text?) Text(text),
                              Text(
                                context.formatDateTime(m.at),
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              },
            ),
            SafeArea(
              child: widget.send == null
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(l10n.chatClosed, textAlign: TextAlign.center),
                    )
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: l10n.sendPhoto,
                            onPressed: _sending
                                ? null
                                : () async {
                                    final photo = await choosePhoto(context);
                                    if (photo != null) _send(photo: photo);
                                  },
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _text,
                              minLines: 1,
                              maxLines: 4,
                              inputFormatters: [
                                LengthLimitingTextInputFormatter(1000),
                              ],
                              textCapitalization: TextCapitalization.sentences,
                              decoration: InputDecoration(
                                hintText: l10n.typeMessage,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.send,
                            onPressed: _sending
                                ? null
                                : () {
                                    final text = _text.text.trim();
                                    if (text.isNotEmpty) _send(text: text);
                                  },
                            icon: _sending
                                ? const ButtonSpinner()
                                : const Icon(Icons.send),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
