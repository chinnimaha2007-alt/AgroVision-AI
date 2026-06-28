import 'package:hive_flutter/hive_flutter.dart';

import '../core/constants/app_constants.dart';
import '../models/chat_message.dart';

class StorageService {
  Future<void> init() async {
    await Hive.initFlutter();
    await Future.wait([
      Hive.openBox(AppConstants.hiveUserBox),
      Hive.openBox(AppConstants.hiveSessionBox),
      Hive.openBox(AppConstants.hiveChatBox),
    ]);
  }

  Box get _chatBox => Hive.box(AppConstants.hiveChatBox);

  List<ChatMessage> loadMessages() {
    return _chatBox.values.whereType<Map>().map(ChatMessage.fromMap).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<void> saveMessage(ChatMessage message) {
    return _chatBox.add(message.toMap());
  }

  Future<void> clearChat() => _chatBox.clear();
}
