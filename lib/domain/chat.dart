/// One chat message. For admins, [mine] means "sent by the customer".
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.mine,
    required this.at,
    this.text,
    this.imageId,
  });

  final int id;
  final bool mine;
  final DateTime at;
  final String? text;
  final String? imageId;
}
