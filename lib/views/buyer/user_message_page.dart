// ignore_for_file: deprecated_member_use

import 'package:apumart/views/shared/chat_list_view_page.dart';
import 'package:apumart/views/shared/chat_search_user_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class UMessagePage extends StatefulWidget {
  const UMessagePage({super.key});

  @override
  State<UMessagePage> createState() => _UMessagePageState();
}

class _UMessagePageState extends State<UMessagePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(

      body: ChatListView(emptyWidget: _buildEmptyMessage()),

      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: FloatingActionButton.extended(onPressed: (){
          Navigator.push(
                  context,
                  CupertinoSheetRoute(
                    builder: (context) => const ChatSearchUserPage(),
                  ),
                );
        }, label: const Text("New Chat")),
      ),
    );
  }

  Widget _buildEmptyMessage() {
    
    final theme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            Icon(
              Icons.chat_bubble_outline,
              size: 80,
              color: theme.secondary,
            ),

            const SizedBox(height: 20),

             Text(
              'No messages yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: theme.primary
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Start a conversation with a buyer or seller.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.primary,
              ),
            ),

            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  CupertinoSheetRoute(
                    builder: (context) => const ChatSearchUserPage(),
                  ),
                );
              },
              icon: const Icon(Icons.search),
              label: const Text('Start New Chat'),
            ),

          ],
        ),
      ),
    );
  }
}