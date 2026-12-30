import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../data/app_data.dart';
import '../providers/api_provider.dart';
import '../services/api_service.dart';
import '../widgets/common_widgets.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});
  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showNewConversationSheet(BuildContext context, ApiProvider api) {
    final teachers = api.teachers;
    if (teachers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No teachers available to message right now.'),
          backgroundColor: AppTheme.primary,
        ),
      );
      return;
    }

    int selectedTeacherId = teachers.first.id;
    final subjectCtrl = TextEditingController(text: 'Academic Inquiry');
    final msgCtrl = TextEditingController();
    bool sending = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final fillColor = isDark ? AppTheme.darkSurface : AppTheme.lightBg;

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('New Faculty Message', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (fieldCtx) {
                    final validTeachers = teachers.where((t) => t.id > 0).toList();
                    final selectedTeacher = validTeachers.isNotEmpty
                        ? validTeachers.firstWhere(
                            (t) => t.id == selectedTeacherId,
                            orElse: () => validTeachers.first,
                          )
                        : teachers.first;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        final pickedId = await showModalBottomSheet<int>(
                          context: ctx,
                          isScrollControlled: true,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                          ),
                          builder: (pickerCtx) {
                            String query = '';
                            return StatefulBuilder(
                              builder: (pickerCtx, setPickerState) {
                                final filtered = validTeachers.where((t) {
                                  if (query.isEmpty) return true;
                                  final q = query.toLowerCase();
                                  return t.name.toLowerCase().contains(q) ||
                                      t.subject.toLowerCase().contains(q);
                                }).toList();

                                return SizedBox(
                                  height: MediaQuery.of(pickerCtx).size.height * 0.68,
                                  child: Column(
                                    children: [
                                      const SizedBox(height: 10),
                                      Container(
                                        width: 40,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade400,
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                                        child: Row(
                                          children: [
                                            const Expanded(
                                              child: Text(
                                                'Select Teacher',
                                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.close_rounded),
                                              onPressed: () => Navigator.pop(pickerCtx),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16),
                                        child: TextField(
                                          onChanged: (v) => setPickerState(() => query = v),
                                          decoration: InputDecoration(
                                            hintText: 'Search teacher or subject...',
                                            prefixIcon: const Icon(Icons.search_rounded, size: 20),
                                            filled: true,
                                            fillColor: fillColor,
                                            contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide.none,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Expanded(
                                        child: ListView.separated(
                                          physics: const AlwaysScrollableScrollPhysics(
                                            parent: BouncingScrollPhysics(),
                                          ),
                                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                                          itemCount: filtered.length,
                                          separatorBuilder: (_, __) => const Divider(height: 1),
                                          itemBuilder: (_, idx) {
                                            final t = filtered[idx];
                                            final isSel = t.id == selectedTeacherId;
                                            return ListTile(
                                              onTap: () => Navigator.pop(pickerCtx, t.id),
                                              selected: isSel,
                                              selectedTileColor: AppTheme.primary.withValues(alpha: 0.08),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              title: Text(
                                                t.name,
                                                style: TextStyle(
                                                  fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              subtitle: Text(
                                                t.subject,
                                                style: const TextStyle(fontSize: 12),
                                              ),
                                              trailing: isSel
                                                  ? const Icon(Icons.check_circle_rounded, color: AppTheme.primary)
                                                  : null,
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        );
                        if (pickedId != null) {
                          setSheetState(() => selectedTeacherId = pickedId);
                        }
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Select Teacher',
                          filled: true,
                          fillColor: fillColor,
                          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
                        ),
                        child: Text(
                          '${selectedTeacher.name} (${selectedTeacher.subject})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: subjectCtrl,
                  decoration: InputDecoration(labelText: 'Subject', filled: true, fillColor: fillColor),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: msgCtrl,
                  maxLines: 3,
                  onChanged: (_) => setSheetState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Message',
                    hintText: 'Write your message to the teacher...',
                    filled: true,
                    fillColor: fillColor,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: sending || selectedTeacherId <= 0 || msgCtrl.text.trim().isEmpty
                        ? null
                        : () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final nav = Navigator.of(context);
                            setSheetState(() => sending = true);
                            final conv = await ApiService.startConversation(
                              teacherId: selectedTeacherId,
                              studentId: api.selectedChild.id,
                              subject: subjectCtrl.text.trim().isEmpty ? 'General Inquiry' : subjectCtrl.text.trim(),
                              message: msgCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (conv != null && mounted) {
                              await api.refreshConversations();
                              nav.push(MaterialPageRoute(builder: (_) => ChatConversationScreen(conversation: conv)));
                            } else if (mounted) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Could not start conversation. Please try again.'),
                                  backgroundColor: AppTheme.red,
                                ),
                              );
                            }
                          },
                    child: sending
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Send Message'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiProvider>();
    final convs = api.conversations.where((c) {
      if (_searchQuery.isEmpty) return true;
      return c.teacherName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.subject.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Faculty Messages'),
        automaticallyImplyLeading: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showNewConversationSheet(context, api),
        icon: const Icon(Icons.add_comment_rounded, size: 18),
        label: const Text('New Message', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search teacher or subject...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.grey),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => api.refreshConversations(),
              color: AppTheme.primary,
              child: convs.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 80),
                        EmptyStateWidget(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: 'No conversations found',
                          subtitle: 'Tap "New Message" below to start a conversation with a teacher.',
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: convs.length,
                    itemBuilder: (context, idx) {
                      final c = convs[idx];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatConversationScreen(conversation: c),
                            ),
                          ),
                          child: Row(
                            children: [
                              Stack(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: const BoxDecoration(
                                      color: AppTheme.primaryLight,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        c.teacherAvatar,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 18,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (c.isOnline)
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        width: 13,
                                        height: 13,
                                        decoration: BoxDecoration(
                                          color: AppTheme.green,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 2),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(c.teacherName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                                        Text(c.lastMessageTime, style: const TextStyle(fontSize: 10, color: AppTheme.grey)),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      c.subject,
                                      style: const TextStyle(fontSize: 11, color: AppTheme.primary, fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      c.lastMessage,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: c.unreadCount > 0 ? AppTheme.dark : AppTheme.grey,
                                        fontWeight: c.unreadCount > 0 ? FontWeight.w700 : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (c.unreadCount > 0) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: AppTheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${c.unreadCount}',
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatConversationScreen extends StatefulWidget {
  final ConversationItem conversation;
  const ChatConversationScreen({super.key, required this.conversation});

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  late ConversationItem _conversation;
  List<ChatMessage> _messages = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _conversation = widget.conversation;
    _loadMessages();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    if (_conversation.id <= 0) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    final msgs = await ApiService.getMessages(_conversation.id);
    if (mounted) {
      setState(() {
        _messages = msgs;
        _loading = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage([String? quickText]) async {
    final text = quickText ?? _msgCtrl.text.trim();
    if (text.isEmpty) return;
    if (quickText == null) _msgCtrl.clear();

    final sent = ChatMessage(sender: 'Parent', message: text, time: 'Just now', isMe: true);
    setState(() => _messages.add(sent));
    _scrollToBottom();

    bool ok = false;
    if (_conversation.id <= 0 && _conversation.teacherId > 0) {
      final api = context.read<ApiProvider>();
      final created = await ApiService.startConversation(
        teacherId: _conversation.teacherId,
        studentId: api.selectedChild.id,
        subject: _conversation.subject.isNotEmpty ? _conversation.subject : 'General Inquiry',
        message: text,
      );
      if (created != null && created.id > 0) {
        _conversation = created;
        ok = true;
      }
    } else {
      final saved = await ApiService.sendMessage(_conversation.id, text);
      ok = saved != null;
    }

    if (!ok && mounted) {
      setState(() => _messages.remove(sent));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to send message. Please check your connection.'),
          backgroundColor: AppTheme.red,
        ),
      );
    } else if (mounted) {
      context.read<ApiProvider>().refreshConversations();
    }
  }

  Future<void> _callTeacher() async {
    final uri = Uri(scheme: 'tel', path: '+9779841000000');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Starting call with ${widget.conversation.teacherName}...')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: CircleIconButton(
          icon: Icons.arrow_back_ios_new,
          onTap: () => Navigator.pop(context),
          size: 38,
        ),
        leadingWidth: 60,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(color: AppTheme.primaryLight, shape: BoxShape.circle),
              child: Center(
                child: Text(
                  widget.conversation.teacherAvatar,
                  style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.primary, fontSize: 14),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.conversation.teacherName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  Text('${widget.conversation.subject} • Online', style: const TextStyle(fontSize: 10, color: AppTheme.green, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Messages',
            onPressed: _loadMessages,
          ),
          IconButton(
            icon: const Icon(Icons.phone_outlined),
            tooltip: 'Call Faculty',
            onPressed: _callTeacher,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading) const AppLinearLoader(),
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: _messages.length,
              itemBuilder: (context, idx) {
                final m = _messages[idx];
                return _MessageBubble(message: m);
              },
            ),
          ),
          // Quick inquiry pill suggestions
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _QuickPill(text: 'How is my child performing?', onTap: () => _sendMessage('How is my child performing in class?')),
                _QuickPill(text: 'Question about homework', onTap: () => _sendMessage('I have an inquiry regarding recent homework.')),
                _QuickPill(text: 'Request 1-on-1 meeting', onTap: () => _sendMessage('Can we schedule a 1-on-1 parent meeting?')),
              ],
            ),
          ),
          const SizedBox(height: 6),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? AppTheme.darkBorder : const Color(0xFFEFF2F7),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.attach_file_rounded, color: AppTheme.grey),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Attach homework solution or image...')),
                );
              },
            ),
            Expanded(
              child: TextField(
                controller: _msgCtrl,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyle(
                  color: isDark ? Colors.white : AppTheme.dark,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  hintText: 'Type your message...',
                  hintStyle: const TextStyle(color: AppTheme.grey, fontSize: 13),
                  filled: true,
                  fillColor: isDark ? AppTheme.darkSurface : AppTheme.lightBg,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: AppTheme.primary, width: 1.5)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
              child: IconButton(
                icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                onPressed: () => _sendMessage(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _QuickPill({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03), blurRadius: 4),
          ],
        ),
        child: Text(
          text,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isDark ? Colors.white70 : const Color(0xFF1E3A8A)),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isMe = message.isMe;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isMe ? AppTheme.primary : (isDark ? AppTheme.darkCard : Colors.white),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
          border: isMe ? null : Border.all(color: isDark ? AppTheme.darkBorder : const Color(0xFFE5E9F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.message,
              style: TextStyle(
                color: isMe ? Colors.white : (isDark ? Colors.white : AppTheme.dark),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.time,
                  style: TextStyle(
                    color: isMe ? Colors.white70 : (isDark ? Colors.white54 : AppTheme.grey),
                    fontSize: 9,
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.done_all, size: 12, color: Color(0xFF93C5FD)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
