import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';

class AdminDeps {
  final SessionController sessionController;
  final RideSeatApi _liveApi;
  final DemoRideSeatApi demoApi;
  final DemoModeController demoMode;

  AdminDeps._(
    this.sessionController,
    this._liveApi,
    this.demoApi,
    this.demoMode,
  );

  RideSeatApi get api => demoMode.enabled ? demoApi : _liveApi;

  void enableDemoMode() {
    demoMode.setEnabled(true);
    demoApi.ensureDemoSession(UserRole.admin);
  }

  void disableDemoMode() {
    demoMode.setEnabled(false);
    sessionController.clear();
  }

  factory AdminDeps.create({String? baseUrl}) {
    final session = SessionController();
    final client = ApiClient(baseUrl: baseUrl, sessionController: session);
    return AdminDeps._(
      session,
      RideSeatApi(client),
      DemoRideSeatApi(client: client, sessionController: session),
      DemoModeController(),
    );
  }
}
