import 'package:get/get.dart';

enum ThemeType {
  dynamic,
  system,
  dark,
  light,
}

class SettingsScreenController extends GetxController {
  final themeModetype = ThemeType.dynamic.obs;
  final currentAppLanguageCode = "en".obs;
  final currentVersion = "1.0.0";

  @override
  void onInit() {
    _setInitValue();
    super.onInit();
  }

  Future<void> _setInitValue() async {
    // themeModetype.value =
    //     ThemeType.values[setBox.get("themeMode", defaultValue: 0)];
    // currentAppLanguageCode.value = setBox.get('currentAppLanguageCode') ?? "en";
  }
}
