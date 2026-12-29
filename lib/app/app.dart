import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/app/router/router_provider.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:gisava/core/theme/theme_controller.dart';
import 'package:material_ui/material_ui.dart';

class Gisava extends ConsumerWidget {
  const Gisava({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final appearance = ref.watch(appAppearanceProvider);

    return MaterialApp.router(
      title: 'GISAVA',
      debugShowCheckedModeBanner: false,
      theme: GisavaTheme.light(),
      darkTheme: GisavaTheme.dark(),
      themeMode: appearance.themeMode,
      routerConfig: router,
      builder: (context, child) {
        final baseMedia = MediaQuery.of(context);
        final disableAnimations =
            baseMedia.disableAnimations || appearance.reduceMotion;

        return MediaQuery(
          data: baseMedia.copyWith(disableAnimations: disableAnimations),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
