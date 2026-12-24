import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/features/savings/data/preview_savings_repository.dart';

class DevPreviewController extends Notifier<PreviewScenario> {
  @override
  PreviewScenario build() => PreviewScenario.off;

  void setScenario(PreviewScenario scenario) {
    state = scenario;
  }
}

final devPreviewScenarioProvider =
    NotifierProvider<DevPreviewController, PreviewScenario>(
      DevPreviewController.new,
    );
