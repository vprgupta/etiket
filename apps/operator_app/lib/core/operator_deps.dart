import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';

class OperatorDeps {
  final SessionController sessionController;
  final RideSeatApi _liveApi;
  final DemoRideSeatApi demoApi;
  final DemoModeController demoMode;

  OperatorDeps._(
    this.sessionController,
    this._liveApi,
    this.demoApi,
    this.demoMode,
  );

  RideSeatApi get api => demoMode.enabled ? demoApi : _liveApi;

  void enableDemoMode({UserRole role = UserRole.operator}) {
    demoMode.setEnabled(true);
    demoApi.ensureDemoSession(role);
  }

  void disableDemoMode() {
    demoMode.setEnabled(false);
    sessionController.clear();
  }

  factory OperatorDeps.create({String? baseUrl}) {
    final session = SessionController();
    final client = ApiClient(baseUrl: baseUrl, sessionController: session);
    return OperatorDeps._(
      session,
      RideSeatApi(client),
      DemoRideSeatApi(client: client, sessionController: session),
      DemoModeController(),
    );
  }
}
