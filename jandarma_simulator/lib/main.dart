import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/save_store.dart';
import 'engine/event_loader.dart';
import 'engine/models.dart';
import 'l10n/tr.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final events = await loadEvents(rootBundle);
  runApp(App(events: events));
}

class App extends StatelessWidget {
  final List<GameEvent> events;
  const App({super.key, required this.events});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: kAppName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: HomeScreen(events: events, store: SaveStore()),
      );
}
