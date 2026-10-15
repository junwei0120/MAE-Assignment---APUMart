// ignore_for_file: unnecessary_underscores

import 'dart:io';
import 'dart:ui';

import 'package:apumart/services/database/chat_service.dart';
import 'package:apumart/services/date_service.dart';
import 'package:apumart/widgets/fullscreen_view.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';


// String _formatSize(int bytes) {
//   if (bytes < 1024) return '$bytes B';
//   if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
//   return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
// }

String _fileNameOf(String path) => path.split(Platform.pathSeparator).last;

class ChatRoomPage extends StatefulWidget {
  final String otherUserId;
  final String otherUserName;

  const ChatRoomPage({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
  });

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final ChatService _chatService = ChatService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _messageFocusNode = FocusNode();
  final ImagePicker _picker = ImagePicker();

  late final String _myId;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _messagesStream;

  bool _marking = false;
  int _uploading = 0; // how many attachments are still being sent

  @override
  void initState() {
    super.initState();
    _myId = _chatService.currentUserId;
    _messagesStream = _chatService.messagesStream(widget.otherUserId);
    _markRead();
  }

  @override
  void dispose() {
    _controller.dispose();
    _messageFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showError(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Failed to send: $e')));
  }

  Future<void> _markRead() async {
    if (_marking) return;
    _marking = true;
    try {
      await _chatService.markAsRead(widget.otherUserId);
    } catch (e) {
      debugPrint('markAsRead failed: $e');
    } finally {
      _marking = false;
    }
  }

  // ---------------- sending ----------------

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();

    try {
      await _chatService.sendTextMessage(
        otherUserId: widget.otherUserId,
        message: text,
      );

      WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToLatestAnimated();
    });

    } catch (e) {
      if (!mounted) return;
      _controller.text = text;
      _showError(e);
    }
  }

  Future<void> _scrollToLatestAnimated() async {
  if (!mounted) return;

  await Future.delayed(
    const Duration(milliseconds: 50),
  );

  if (!_scrollController.hasClients) return;

  await _scrollController.animateTo(
    0,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
  );
}

  // show attach camera or photo
  void _showAttachMenu() {
    _hideKeyboard();

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(sheetContext);
                _takePhoto();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Photos'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickPhotos();
              },
            ),

          ],
        ),
      ),
    );
  }

  Future<void> _takePhoto() async {
    
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1600,
      );
      if (photo == null) return;

      await _sendImages([File(photo.path)]);
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _pickPhotos() async {
    _hideKeyboard();

    try {

      // 4. Open gallery
      final photos = await _picker.pickMultiImage(
        imageQuality: 70,
        maxWidth: 1600,
        requestFullMetadata: false
      );

      if (photos.isEmpty) return;

      // 5. Send selected images
      await _sendImages(
        photos.map((x) => File(x.path)).toList(),
      );
    } catch (e) {
      _showError(e);
    }
  }


  Future<void> _sendImages(List<File> files) =>
      _sendAttachments(files, isImage: true);

  // Sends one message per attachment, one after another
  Future<void> _sendAttachments(
    List<File> files, {
    required bool isImage,
  }) async {
    if (files.isEmpty) return;

    setState(() => _uploading += files.length);

    for (final file in files) {
      try {
        final name = _fileNameOf(file.path);

        if (isImage) {
          await _chatService.sendImageMessage(
            otherUserId: widget.otherUserId,
            file: file,
            fileName: name,
          );
        } 
      } catch (e) {
        _showError(e);
      } finally {
        if (mounted) setState(() => _uploading--);
      }
    }
  }


  void _openImage(String url) {
    Navigator.push(
      context,
      CupertinoPageRoute(builder: (_) => FullScreenView(imagePath: [url],)),
    );
  }

  void _hideKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();

    SystemChannels.textInput.invokeMethod<void>(
      'TextInput.hide',
    );
  }

  Future<void> _recallMessage(
    Map<String, dynamic> data,
  ) async {
    final messageId =
        data['messageId']?.toString();

    if (messageId == null || messageId.isEmpty) {
      return;
    }

    try {
      await _chatService.recallMessage(
        otherUserId: widget.otherUserId,
        messageId: messageId,
      );
    } catch (e) {
      _showError(e);
    }
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;
    
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        leading: IconButton(onPressed: (){
          Navigator.pop(context);
        }, icon: Icon(Icons.arrow_back_ios_new)),
        backgroundColor: Colors.transparent,
        foregroundColor: theme.primary,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 75,
        title: Text(widget.otherUserName),
        centerTitle: true,
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 50.0, sigmaY: 50.0),
            child: Container(
              decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Column(
          children: [
            Expanded(child: _buildMessages()),
            if (_uploading > 0) _buildUploadingBar(),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadingBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LinearProgressIndicator(minHeight: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(
            'Sending $_uploading attachment${_uploading > 1 ? 's' : ''}...',
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildMessages() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _messagesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Center(child: Text('Say hi 👋'));
        }

        final hasUnseen = docs.any((d) {
          final m = d.data();
          return m['receiverId'] == _myId && m['seen'] == false;
        });

        if (hasUnseen) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _markRead();
          });
        }

        final messages = docs.reversed.toList();

        return Scrollbar(
          interactive: true,
          controller: _scrollController,
          thumbVisibility: true,
          trackVisibility: true,
          thickness: 5,
          radius: const Radius.circular(10),
          child: ListView.builder(
            controller: _scrollController,
            reverse: true,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: messages.length,
            itemBuilder: (context, index) {
          
            final doc = messages[index];
          
              final data = {
                ...doc.data(),
                'messageId': doc.id,
              };
          
              final time =
                  toDate(data['timestamp']) ?? DateTime.now();
          
              final older = index + 1 < messages.length
                  ? messages[index + 1].data()
                  : null;
              final olderTime = older == null
                  ? null
                  : (toDate(older['timestamp']) ?? DateTime.now());
          
              final showDate = olderTime == null || !isSameDay(time, olderTime);
          
              return Column(
                children: [
                  if (showDate) _buildDateChip(time),
                  _buildBubble(data, time),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildDateChip(DateTime time) {
    final theme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: theme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          formatDayLabel(time),
          style: TextStyle(fontSize: 12, color: theme.onSurfaceVariant),
        ),
      ),
    );
  }

  Widget _buildBubble(
    Map<String, dynamic> data,
    DateTime time,
  ) {
    final theme = Theme.of(context).colorScheme;

    final isMe = data['senderId'] == _myId;
    final seen = data['seen'] == true;

    final bubbleColor =
        isMe ? theme.primary : theme.surfaceContainerHighest;

    final textColor =
        isMe ? theme.onPrimary : theme.onSurface;

    final metaColor =
        isMe ? theme.onPrimary.withValues(alpha: 0.7) : theme.outline;

    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onLongPress: () {
        _showMessageMenu(data);
      },
      child: Align(
        alignment:
            isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth:
                MediaQuery.of(context).size.width * 0.75,
          ),
          child: Container(
            margin: const EdgeInsets.symmetric(
              vertical: 3,
            ),
            padding: const EdgeInsets.fromLTRB(
              8,
              8,
              8,
              6,
            ),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft:
                    Radius.circular(isMe ? 16 : 4),
                bottomRight:
                    Radius.circular(isMe ? 4 : 16),
              ),
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildContent(
                  data,
                  textColor,
                  metaColor,
                ),

                const SizedBox(height: 3),

                Padding(
                  padding:
                      const EdgeInsets.only(right: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatTime(time),
                        style: TextStyle(
                          fontSize: 11,
                          color: metaColor,
                        ),
                      ),

                      if (isMe) ...[
                        const SizedBox(width: 4),

                        Icon(
                          seen
                              ? Icons.done_all
                              : Icons.done,
                          size: 14,
                          color: seen
                              ? Colors.lightBlueAccent
                              : metaColor,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // show each message function copy, detele...
void _showMessageMenu(
  Map<String, dynamic> data,
) {
  final isMe = data['senderId'] == _myId;

  final type =
      data['type']?.toString() ?? 'text';

  final isImage = type == 'image';

   final isRecalled =
      data['recalled'] == true ||
      type == 'recalled';


  showCupertinoModalPopup(
    context: context,
    builder: (menuContext) {
      return CupertinoActionSheet(
        actions: [

          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(menuContext);

              // _replyToMessage(data);
            },
            child: const Text('Reply'),
          ),

          if (!isImage)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(menuContext);

                final message =
                    data['message']
                        ?.toString() ??
                    '';

                Clipboard.setData(
                  ClipboardData(
                    text: message,
                  ),
                );
              },
              child: const Text('Copy'),
            ),

          if (isImage)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(menuContext);

                // final imageUrl =
                //     data['fileUrl']
                //         ?.toString() ??
                //     '';

                // _copyImage(imageUrl);
              },
              child: const Text('Copy Image'),
            ),

          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(menuContext);

              // _forwardMessage(data);
            },
            child: const Text('Forward'),
          ),

          if (isMe && !isRecalled)
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () {
                Navigator.pop(menuContext);

                 _recallMessage(data);
              },
              child: const Text('Recall'),
            ),
        ],

        cancelButton:
            CupertinoActionSheetAction(
          onPressed: () {
            Navigator.pop(menuContext);
          },
          child: const Text('Cancel'),
        ),
      );
    },
  );
}



  // Picks the right content by message type
Widget _buildContent(
  Map<String, dynamic> data,
  Color textColor,
  Color metaColor,
) {
  final type = data['type']?.toString() ?? 'text';

  switch (type) {
    case 'image':
      return _buildImage(
        data['fileUrl']?.toString() ?? '',
      );

    case 'recalled':
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.arrow_uturn_left,
            size: 15,
            color: textColor.withValues(alpha: 0.65),
          ),
          const SizedBox(width: 6),
          Text(
            'This message was recalled',
            style: TextStyle(
              color: textColor.withValues(alpha: 0.65),
              fontSize: 14,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );

    default:
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 4,
        ),
        child: Text(
          data['message']?.toString() ?? '',
          style: TextStyle(
            color: textColor,
            fontSize: 15,
          ),
        ),
      );
  }
}

  Widget _buildImage(String url) {
    return GestureDetector(
      onTap: url.isEmpty ? null : () => _openImage(url),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 220,
          height: 220,
          child: url.isEmpty
              ? const Center(child: Icon(Icons.broken_image_outlined))
              : Image.network(
                  url,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (_, __, ___) =>
                      const Center(child: Icon(Icons.broken_image_outlined)),
                ),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    final theme = Theme.of(context).colorScheme;


    return ClipRRect(
      child: BackdropFilter(
         filter: ImageFilter.blur(sigmaX: 50.0, sigmaY: 50.0),
        child: Container(
          decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: _showAttachMenu,
                    icon: const Icon(Icons.attach_file_rounded),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Type a message',
                        filled: false,
                        fillColor: theme.surfaceContainerHighest,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}