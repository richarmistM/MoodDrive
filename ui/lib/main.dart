import 'dart:async';
import 'package:get_storage/get_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:logging/logging.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:media_kit/media_kit.dart'; // Provides [Player], [Media], [Playlist] etc.

//
import './common/localization.dart';
import './controllers/player.dart';
import './controllers/emotion.dart';

import './pages/player.dart';
import './pages/emotion.dart';
import './pages/car_player.dart';

import './services/data.dart';

final logger = Logger('main');
Future<void> main(List<String> args) async {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('google_fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['google_fonts'], license);
  });
  //
  Logger.root.level = Level.ALL; // defaults to Level.INFO
  Logger.root.onRecord.listen((record) {
    debugPrint('${record.level.name}: ${record.time}: ${record.message}');
  });
  //
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  //

  runMainApp(args);
}

void runMainApp(List<String> args) async {
  logger.info("launch args:  $args");
  await initServices();
  // runZonedGuarded(() {
  //   runApp(const MainApp());
  // }, (error, stackTrace) {
  //   // 处理未捕获的异常
  //   logger.info('Uncaught exception: $error');
  //   logger.info('Stack trace: $stackTrace');
  // });

  runApp(const MainApp());
}

//注册服务
Future<void> initServices() async {
  await GetStorage.init("Settings");
  Get.put<DataService>(DataService());
  Get.lazyPut<EmotionController>(() => EmotionController());
  Get.lazyPut<PlayerController>(() => PlayerController());
  logger.info("services inited");
}

//路由
var routers = [
  GetPage(name: "/", page: () => PlayerPage()),
  GetPage(name: "/emotion", page: () => EmotionPage()),
  GetPage(name: "/car", page: () => CarPlayerPage()),
  GetPage(name: "/error", page: () => EmotionPage()),
];

final botToastBuilder = BotToastInit();

void localLogWriter(String text, {bool isError = false}) {
  logger.info(text);
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      enableLog: true,
      logWriterCallback: localLogWriter,
      defaultTransition: Transition.fade,
      title: 'app'.tr,
      navigatorObservers: [
        // FirebaseAnalyticsObserver(analytics: analytics),
        BotToastNavigatorObserver(),
      ],
      builder: (context, child) {
        child = botToastBuilder(context, child);
        return child;
      },
      // theme: MyTheme.lightTheme,
      // darkTheme: MyTheme.darkTheme,
      // themeMode: MyTheme.currentThemeMode(),
      theme: ThemeData(
        fontFamily: GoogleFonts.notoSansSc().fontFamily,
        useMaterial3: true,
      ),
      // theme: ThemeData(
      //     colorSchemeSeed: const Color(0xff6750a4), useMaterial3: true),
      translations: Messages(), // your translations
      locale: Get.deviceLocale,
      fallbackLocale: const Locale(
        'en',
        'US',
      ), // specify the fallback locale in case an invalid locale is selected.
      debugShowCheckedModeBanner: false,
      initialRoute: '/car',
      getPages: routers,
    );
  }
}
