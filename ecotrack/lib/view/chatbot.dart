import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// --- Groq API Key ---
const String _groqApiKey =
    '';

// --- Color Palette ---
const Color kBackgroundColorStart = Color(0xFFE3F3F3);
const Color kBackgroundColorEnd = Color(0xFFD7F0E8);
const Color kBotBubbleColor = Color(0xFFFFFFFF);
const Color kUserBubbleColor = Color(0xFF2DB684);
const Color kQuickReplyColor = Color(0xFFFFFFFF);
const Color kSendButtonColor = Color(0xFF2DB684);
const Color kTextFieldBackgroundColor = Color(0xFFFFFFFF);
const Color kAppBarTextColor = Color(0xFF333333);
const Color kHintTextColor = Color(0xFF888888);
const Color kOnlineStatusColor = Color(0xFF2DB684);

class ChatMessage {
  final String text;
  final bool isUser;
  final bool isAqiInfo;
  final bool isError;

  ChatMessage({
    required this.text,
    required this.isUser,
    this.isAqiInfo = false,
    this.isError = false,
  });
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _messages.addAll([
      ChatMessage(
        text:
            "Hello! I'm EcoMate, your eco-friendly assistant. I'm here to help you with environmental questions, eco tips, and guide you through EcoTrack AI features! 🌿",
        isUser: false,
      ),
      ChatMessage(
        text:
            "What would you like to know about today? You can ask me anything eco-related or use the quick options below!",
        isUser: false,
      ),
    ]);
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  final List<String> _environmentKeywords = [
    "environment",
    "climate",
    "pollution",
    "eco",
    "green",
    "aqi",
    "global warming",
    "sustainability",
    "waste",
    "plastic",
    "recycle",
    "air quality",
    "carbon",
    "nature",
    "forest",
    "biodiversity",
    "tree",
    "garbage",
    "compost",
    "emissions",
    "conservation",
    "wildlife",
    "energy",
    "water",
    "solar",
    "wind",
    "environmental",
    "ecology",
    "environmentally",
    "eco-friendly",
    "eco friendly",
    "dispose",
    "nitrogen",
    "oxygen",
    "ozone",
    "greenhouse",
    "deforestation",
    "renewable",
  ];

  bool _isEnvironmentTopic(String input) {
    return _environmentKeywords.any((kw) => input.toLowerCase().contains(kw));
  }

  String _cleanMarkdown(String text) {
    text = text.replaceAllMapped(
      RegExp(r'\*\*(.+?)\*\*', dotAll: true),
      (m) => m.group(1) ?? '',
    );
    text = text.replaceAllMapped(
      RegExp(r'\*(.+?)\*', dotAll: true),
      (m) => m.group(1) ?? '',
    );
    text = text.replaceAll(RegExp(r'#{1,6}\s?'), '');
    text = text.replaceAll(RegExp(r'^\*\s', multiLine: true), '🔹 ');
    text = text.replaceAll(RegExp(r'^-\s', multiLine: true), '🔹 ');
    text = text.replaceAll('**', '').replaceAll('__', '');
    return text.trim();
  }

  String _getFriendlyError(dynamic error) {
    final errStr = error.toString().toLowerCase();
    if (errStr.contains('503') || errStr.contains('unavailable')) {
      return "EcoMate is a bit busy right now 🌿\nPlease try again in a moment!";
    } else if (errStr.contains('network') || errStr.contains('socket')) {
      return "No internet connection 📶\nPlease check your network and try again.";
    } else if (errStr.contains('quota') || errStr.contains('limit')) {
      return "Daily limit reached 🌙\nPlease try again tomorrow.";
    } else if (errStr.contains('timeout')) {
      return "Request timed out ⏱️\nPlease try again.";
    } else {
      return "Something went wrong 🌱\nPlease try again!";
    }
  }

  void _handleSubmitted(String text) {
    if (text.trim().isEmpty) return;

    _textController.clear();
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _isLoading = true;
    });
    _scrollToBottom();

    if (!_isEnvironmentTopic(text)) {
      setState(() {
        _isLoading = false;
        _messages.add(
          ChatMessage(
            text:
                "Sorry, I can only help with environment-related questions. 🌱",
            isUser: false,
          ),
        );
      });
      _scrollToBottom();
      return;
    }

    _getGroqResponse(text)
        .then((response) {
          final cleaned = _cleanMarkdown(response);
          setState(() {
            _isLoading = false;
            _messages.add(ChatMessage(text: cleaned, isUser: false));
          });
          _scrollToBottom();
        })
        .catchError((error) {
          setState(() {
            _isLoading = false;
            _messages.add(
              ChatMessage(
                text: _getFriendlyError(error),
                isUser: false,
                isError: true,
              ),
            );
          });
          _scrollToBottom();
        });
  }

  Future<String> _getGroqResponse(String prompt) async {
    final response = await http.post(
      Uri.parse('https://.groq.com/openai/v1/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_groqApiKey',
      },
      body: jsonEncode({
        'model': 'llama-3.1-8b-instant',
        'messages': [
          {
            'role': 'system',
            'content': '''You are EcoMate, an AI assistant for EcoTrack app. 🌍
You ONLY answer questions related to environment, sustainability,
ecology, pollution, green practices, or eco-friendly topics.

RESPONSE STYLE RULES:
- Always start with a relevant emoji + short intro line
- Use emojis frequently
- Break info into short points:
  🔹 Point one
  🔹 Point two
- Keep each point SHORT (1 line max)
- Add a friendly closing line with emoji
- NEVER use **, *, ##, _, or backticks
- Plain text only

If not environment-related, reply:
"Sorry, I can only help with environment-related questions. 🌱"''',
          },
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 500,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'];
    } else {
      throw Exception('API Error: ${response.statusCode}');
    }
  }

  void _scrollToBottom() {
    Timer(const Duration(milliseconds: 100), () {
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
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [kBackgroundColorStart, kBackgroundColorEnd],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: _messages.length + (_isLoading ? 1 : 0) + 1,
                itemBuilder: (context, index) {
                  if (index < _messages.length) {
                    final message = _messages[index];
                    if (message.isAqiInfo) return _buildAqiInfoMessage();
                    if (message.isError)
                      return _buildErrorMessage(message.text);
                    return message.isUser
                        ? _buildUserMessage(message.text)
                        : _buildBotMessage(message.text);
                  }
                  if (_isLoading && index == _messages.length) {
                    return _buildTypingIndicator();
                  }
                  return _buildQuickReplies();
                },
              ),
            ),
            _buildTextInputArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: const Icon(Icons.arrow_back, color: kAppBarTextColor),
            ),
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF2DB684),
                  radius: 20,
                  child: Image.asset(
                    'assets/svg/chatboticon.png',
                    height: 24,
                    width: 24,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'EcoMate',
                      style: TextStyle(
                        color: kAppBarTextColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'Your Eco Assistant 🤖',
                      style: TextStyle(
                        color: kAppBarTextColor.withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Icon(Icons.info_outline, color: kAppBarTextColor),
          ],
        ),
      ),
    );
  }

  Widget _buildBotMessage(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF2DB684),
            radius: 16,
            child: Image.asset(
              'assets/svg/chatboticon.png',
              height: 18,
              width: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: kBotBubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 15,
                  color: kAppBarTextColor,
                  height: 1.6,
                ),
                softWrap: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: Colors.orange.shade300,
            radius: 16,
            child: const Icon(
              Icons.warning_amber_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                border: Border.all(color: Colors.orange.shade200),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.orange.shade800,
                  height: 1.6,
                ),
                softWrap: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserMessage(String text) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(top: 8, bottom: 8, left: 60),
        padding: const EdgeInsets.all(14),
        decoration: const BoxDecoration(
          color: kUserBubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(4),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 15,
            color: Colors.white,
            height: 1.6,
          ),
          softWrap: true,
        ),
      ),
    );
  }

  Widget _buildAqiInfoMessage() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF2DB684),
            radius: 16,
            child: Image.asset(
              'assets/svg/chatboticon.png',
              height: 18,
              width: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: kBotBubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AQI (Air Quality Index) measures air pollution levels from 0–500. 📊',
                    style: TextStyle(
                      fontSize: 15,
                      color: kAppBarTextColor,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildAqiLegendItem(Colors.green, '0–50', 'Good (Safe)'),
                  const SizedBox(height: 6),
                  _buildAqiLegendItem(
                    Colors.yellow.shade700,
                    '51–100',
                    'Moderate',
                  ),
                  const SizedBox(height: 6),
                  _buildAqiLegendItem(
                    Colors.orange,
                    '101–150',
                    'Unhealthy for Sensitive Groups',
                  ),
                  const SizedBox(height: 6),
                  _buildAqiLegendItem(Colors.red, '151–200', 'Unhealthy'),
                  const SizedBox(height: 6),
                  _buildAqiLegendItem(
                    Colors.purple,
                    '201–300',
                    'Very Unhealthy',
                  ),
                  const SizedBox(height: 6),
                  _buildAqiLegendItem(Colors.brown, '301+', 'Hazardous'),
                  const SizedBox(height: 12),
                  const Text(
                    'High AQI can cause respiratory issues, especially for sensitive individuals. 😷',
                    style: TextStyle(
                      fontSize: 14,
                      color: kAppBarTextColor,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAqiLegendItem(Color color, String range, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          '$range: $label',
          style: const TextStyle(fontSize: 14, color: kAppBarTextColor),
        ),
      ],
    );
  }

  Widget _buildQuickReplies() {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          _buildQuickReplyChip('🌬️ What is AQI?'),
          _buildQuickReplyChip('♻️ How to dispose plastic?'),
          _buildQuickReplyChip('🌱 Eco Tips'),
          _buildQuickReplyChip('☀️ Renewable Energy'),
        ],
      ),
    );
  }

  Widget _buildQuickReplyChip(String text) {
    return ActionChip(
      label: Text(text),
      onPressed: () => _handleSubmitted(text),
      backgroundColor: kQuickReplyColor,
      labelStyle: const TextStyle(color: kAppBarTextColor, fontSize: 13),
      shape: const StadiumBorder(),
      elevation: 1,
      pressElevation: 3,
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF2DB684),
            radius: 16,
            child: Image.asset(
              'assets/svg/chatboticon.png',
              height: 18,
              width: 18,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: kBotBubbleColor,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: const Text(
              "EcoMate is typing...",
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: kHintTextColor,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextInputArea() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: kTextFieldBackgroundColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 4,
                  backgroundColor: kOnlineStatusColor,
                ),
                const SizedBox(width: 8),
                Text(
                  'EcoMate is online',
                  style: TextStyle(
                    color: kHintTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: TextField(
                    controller: _textController,
                    onSubmitted: _handleSubmitted,
                    textInputAction: TextInputAction.send,
                    decoration: InputDecoration(
                      hintText: 'Ask me anything eco-friendly...',
                      hintStyle: const TextStyle(color: kHintTextColor),
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.mic, color: kHintTextColor, size: 24),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _handleSubmitted(_textController.text),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    color: kSendButtonColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.send, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
