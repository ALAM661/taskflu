import 'services/assistant_service.dart';

import 'package:material_ui/material_ui.dart';

import 'models/chat_message.dart';

class AiChatScreen extends StatefulWidget {
  final String firstName;
  final VoidCallback onBack;

  const AiChatScreen({
    super.key,
    required this.firstName,
    required this.onBack,
  });

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  static const dark = Color(0xFF082B65);
  static const primary = Color(0xFF1459B8);
  static const red = Color(0xFFD00012);
  static const background = Color(0xFFF4F8FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  final controller = TextEditingController();
  final scrollController = ScrollController();

  final List<ChatMessage> messages = [];

  @override
  void initState() {
    super.initState();
    welcome();
  }

  void welcome() {
    messages.add(
      ChatMessage(
        text:
            'Bonjour ${widget.firstName} ! 👋\n\n'
            'Je suis Carrez AI, votre assistant personnel.\n\n'
            'Comment puis-je vous aider aujourd’hui ?',
        isUser: false,
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void notify(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  bool isSending = false;

  Future<void> sendMessage([String? value]) async {
    final text = (value ?? controller.text).trim();

    if (text.isEmpty || isSending) return;

    if (text.length > 2000) {
      notify('Votre message est trop long.');
      return;
    }

    final previous = messages.skip(1).toList();

    final recent = previous.length > 10
        ? previous.sublist(previous.length - 10)
        : previous;

    final history = recent
        .map(
          (message) => <String, String>{
            'role': message.isUser ? 'user' : 'assistant',
            'content': message.text.length > 4000
                ? message.text.substring(0, 4000)
                : message.text,
          },
        )
        .toList();

    setState(() {
      isSending = true;

      messages.add(ChatMessage(text: text, isUser: true));
    });

    controller.clear();
    scrollToBottom();

    try {
      final reply = await AssistantService.instance.chat(
        message: text,
        history: history,
      );

      if (!mounted) return;

      setState(() {
        messages.add(ChatMessage(text: reply, isUser: false));
      });
    } catch (_) {
      if (!mounted) return;

      notify('Carrez AI est temporairement indisponible. Veuillez reessayer.');
    } finally {
      if (mounted) {
        setState(() {
          isSending = false;
        });

        scrollToBottom();
      }
    }
  }

  void resetConversation() {
    if (isSending) return;
    setState(() {
      messages.clear();
      welcome();
    });
  }

  Widget header() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [dark, primary]),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: primary,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Carrez AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Votre assistant intelligent',
                  style: TextStyle(color: Color(0xFFDCEBFA), fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Contacter un conseiller',
            onPressed: widget.onBack,
            icon: const Icon(Icons.headset_mic_outlined, color: Colors.white),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (_) => resetConversation(),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'new',
                child: Text('Nouvelle conversation'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget messageBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        mainAxisAlignment: message.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            const CircleAvatar(
              radius: 19,
              backgroundColor: Color(0xFFEAF1FF),
              child: Icon(Icons.auto_awesome, color: primary, size: 19),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: message.isUser
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: message.isUser ? primary : const Color(0xFFF0F5FC),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: SelectableText(
                      message.text,
                      style: TextStyle(
                        color: message.isUser ? Colors.white : dark,
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    message.isUser ? 'Vous' : 'Carrez AI',
                    style: const TextStyle(color: muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget suggestion(String title, IconData icon) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => sendMessage(title),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(icon, color: primary, size: 23),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget suggestions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Comment puis-je vous accompagner ?',
          style: TextStyle(color: muted, fontSize: 13),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            return GridView.count(
              crossAxisCount: constraints.maxWidth >= 500 ? 2 : 1,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              mainAxisExtent: 65,
              children: [
                suggestion('Consulter mon contrat', Icons.shield_outlined),
                suggestion('Suivre mes paiements', Icons.credit_card_outlined),
                suggestion('Obtenir un document', Icons.file_download_outlined),
                suggestion('Déclarer un sinistre', Icons.warning_amber_rounded),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget inputArea() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: border)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: background,
              border: Border.all(color: border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Joindre un document',
                  onPressed: () =>
                      notify('Les pièces jointes seront bientôt disponibles.'),
                  icon: const Icon(Icons.attach_file, color: muted),
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (value) => sendMessage(value),
                    decoration: const InputDecoration(
                      hintText: 'Écrivez votre message...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Parler avec Carrez AI',
                  onPressed: () =>
                      notify('La conversation vocale sera bientôt disponible.'),
                  icon: const Icon(Icons.mic_none, color: primary),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    tooltip: 'Envoyer',
                    onPressed: isSending ? null : () => sendMessage(),
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Carrez AI peut faire des erreurs. '
            'Vérifiez les informations importantes.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Retour à l’assistance'),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: border),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        header(),
                        Expanded(
                          child: ListView(
                            controller: scrollController,
                            padding: const EdgeInsets.all(20),
                            children: [
                              const Center(
                                child: Text(
                                  'Aujourd’hui',
                                  style: TextStyle(color: muted, fontSize: 12),
                                ),
                              ),
                              const SizedBox(height: 22),
                              ...messages.map(messageBubble),

                              if (isSending)
                                const Padding(
                                  padding: EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 19,
                                        height: 19,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: primary,
                                        ),
                                      ),
                                      SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          'Carrez AI est en train de repondre...',
                                          style: TextStyle(
                                            color: muted,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (messages.length == 1) suggestions(),
                            ],
                          ),
                        ),
                        inputArea(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: ListTile(
                    leading: const Icon(
                      Icons.support_agent_outlined,
                      color: red,
                      size: 30,
                    ),
                    title: const Text(
                      'Besoin d’un conseiller humain ?',
                      style: TextStyle(
                        color: dark,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right, color: red),
                    onTap: widget.onBack,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
