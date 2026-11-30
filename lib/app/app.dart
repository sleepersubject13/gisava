import 'package:material_ui/material_ui.dart';

class Gisava extends StatefulWidget {
  const Gisava({super.key});
  @override
  State<Gisava> createState() => _GisavaState();
}

class _GisavaState extends State<Gisava> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gisava',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(appBar: AppBar(title: Text("Gisava"))),
    );
  }
}
