import 'package:flutter/material.dart';

/// Глобальные ключи приложения: показать экран или сообщение из кода без BuildContext
/// (капча при ответе API, сообщение о блокировке аккаунта).
final appNavigatorKey = GlobalKey<NavigatorState>();
final appMessengerKey = GlobalKey<ScaffoldMessengerState>();
