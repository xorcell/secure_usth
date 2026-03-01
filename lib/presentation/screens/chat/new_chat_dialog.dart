import 'package:flutter/material.dart';

class NewChatDialog extends StatefulWidget {
  const NewChatDialog({Key? key}) : super(key: key);

  @override
  State<NewChatDialog> createState() => _NewChatDialogState();
}

class _NewChatDialogState extends State<NewChatDialog> {
  final _usernameController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Chat'),
      content: TextField(
        controller: _usernameController,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Username',
          hintText: 'Enter recipient username',
          prefixIcon: Icon(Icons.person_outline),
          border: OutlineInputBorder(),
        ),
        onSubmitted: (value) {
          if (value.isNotEmpty) {
            Navigator.of(context).pop(value.trim());
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final username = _usernameController.text.trim();
            if (username.isNotEmpty) {
              Navigator.of(context).pop(username);
            }
          },
          child: const Text('Start Chat'),
        ),
      ],
    );
  }
}