// lib/services/notificacion_service.dart

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Handler para mensajes en background (debe ser top-level, fuera de la clase)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Notificación en background: ${message.notification?.title}');
}

class NotificacionService {
  static final _messaging          = FirebaseMessaging.instance;
  static final _localNotifications = FlutterLocalNotificationsPlugin();

  // Canal de notificaciones Android
  static const _channel = AndroidNotificationChannel(
    'acp_bines_channel',
    'ACP Bines',
    description: 'Alertas de inventario y movimientos de bines',
    importance: Importance.high,
    enableVibration: true,
    playSound: true,
  );

  // Inicializar todo el sistema de notificaciones
  static Future<void> inicializar() async {
    // Registrar handler de background
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Solicitar permisos
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Crear canal Android
    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // Configurar notificaciones locales
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings     = DarwinInitializationSettings();
    const initSettings    = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _localNotifications.initialize(initSettings);

    // Mostrar notificaciones en foreground como heads-up
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Handler para notificaciones mientras la app está abierta
    FirebaseMessaging.onMessage.listen(_mostrarNotificacionLocal);

    // Handler cuando el usuario toca la notificación y abre la app
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      print('App abierta desde notificación: ${message.notification?.title}');
    });
  }

  // Mostrar notificación local (cuando la app está en foreground)
  static void _mostrarNotificacionLocal(RemoteMessage message) {
    final notif = message.notification;
    if (notif == null) return;

    _localNotifications.show(
      notif.hashCode,
      notif.title,
      notif.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          enableVibration: true,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // Obtener token FCM del dispositivo actual
  static Future<String?> obtenerToken() async {
    try {
      final token = await _messaging.getToken();
      print('FCM Token: $token');
      return token;
    } catch (e) {
      print('Error obteniendo token FCM: $e');
      return null;
    }
  }

  // Escuchar renovación automática del token FCM
  static void escucharRenovacionToken(Function(String) onNuevoToken) {
    _messaging.onTokenRefresh.listen(onNuevoToken);
  }
}