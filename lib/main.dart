import 'package:material_ui/material_ui.dart';

import 'data/api.dart';
import 'data/preferences.dart';
import 'presentation/components.dart';
import 'presentation/screens.dart';

void main() => runApp(const Store());

class Store extends StatefulWidget {
  const Store({super.key});
  @override
  State<Store> createState() => _StoreState();
}

class _StoreState extends State<Store> {
  final client = createClient();
  late final api = ProductApi(client);
  final storage = Preferences();

  @override
  void dispose() {
    client.close(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'KaniShop',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ru'),
    supportedLocales: const [Locale('ru')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(seedColor: accent)
          .copyWith(primary: accent, onSurface: ink, surface: paper),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        height: 72,
        backgroundColor: Colors.white,
        elevation: 0,
        indicatorColor: Color(0xffe4ece6),
      ),
    ),
    home: StoreHome(api, storage),
  );
}
