import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gisava/app/router/router_provider.dart';
import 'package:material_ui/material_ui.dart';

class Gisava extends ConsumerWidget {
  const Gisava({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Gisava',
      debugShowCheckedModeBanner: true,
      theme: ThemeData(),
      routerConfig: router,
    );
  }
}
