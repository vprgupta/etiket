import 'package:flutter/foundation.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';

class AppPreferencesController extends ChangeNotifier {
  String languageCode = 'en'; // 'en' | 'ne'
  bool whatsappPickupAlerts = true;
  bool routeAreaAlarm = true;
  bool tripStatusUpdates = true;
  String preferredPaymentMethod = 'esewa'; // 'esewa' | 'khalti' | 'card_gateway'

  void setLanguage(String code) {
    if (languageCode == code) return;
    languageCode = code;
    notifyListeners();
  }

  void setNotificationPrefs({
    bool? whatsapp,
    bool? alarm,
    bool? updates,
  }) {
    if (whatsapp != null) whatsappPickupAlerts = whatsapp;
    if (alarm != null) routeAreaAlarm = alarm;
    if (updates != null) tripStatusUpdates = updates;
    notifyListeners();
  }

  void setPreferredPaymentMethod(String method) {
    if (preferredPaymentMethod == method) return;
    preferredPaymentMethod = method;
    notifyListeners();
  }
}

class AppDependencies {
  final SessionController sessionController;
  final ApiClient apiClient;
  final RideSeatApi _liveApi;
  final DemoRideSeatApi demoApi;
  final DemoModeController demoMode;
  final RideSeatWsClient wsClient;
  final AppPreferencesController preferences;

  AppDependencies._({
    required this.sessionController,
    required this.apiClient,
    required RideSeatApi liveApi,
    required this.demoApi,
    required this.demoMode,
    required this.wsClient,
    required this.preferences,
  }) : _liveApi = liveApi;

  RideSeatApi get api => demoMode.enabled ? demoApi : _liveApi;

  void enableDemoMode() {
    demoMode.setEnabled(true);
    demoApi.ensureDemoSession(UserRole.passenger);
  }

  void disableDemoMode() {
    demoMode.setEnabled(false);
    sessionController.clear();
  }

  factory AppDependencies.create({String? baseUrl}) {
    final session = SessionController();
    final client = ApiClient(baseUrl: baseUrl, sessionController: session);
    return AppDependencies._(
      sessionController: session,
      apiClient: client,
      liveApi: RideSeatApi(client),
      demoApi: DemoRideSeatApi(client: client, sessionController: session),
      demoMode: DemoModeController(),
      wsClient: RideSeatWsClient(),
      preferences: AppPreferencesController(),
    );
  }
}
