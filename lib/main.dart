import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:wikimemory/core/translator.dart";
import "package:wikimemory/screens/home_screen.dart";
import "package:wikimemory/style/theme.dart";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  await Translator.instance.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: tr("app.title"),
      theme: Styles.themeData,
      home: const HomeScreen(),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
