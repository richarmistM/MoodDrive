import 'dart:convert';
import 'dart:math';

import 'package:bot_toast/bot_toast.dart';

import 'package:get/get.dart';
import 'package:logging/logging.dart';

import 'package:get_storage/get_storage.dart';

class JsonResponse {
  final int code;
  final Map<String, dynamic> messages;

  JsonResponse({required this.code, required this.messages});

  // factory JsonResponse.fromJson(Map<String, dynamic> json) => JsonResponse(
  //       code: json["code"],
  //       message: json["message"],
  //       ok: json["ok"],
  //     );
  (String errorCode, String errorMessage) get errorInfo {
    if (!hasError()) {
      return ("", "");
    }
    return (messages["error"]["code"].toString(), messages["error"]["message"]);
  }

  Map<String, dynamic> toJson() => {
    "code": code,
    "messages": messages,
    "ok": isOk(),
    "verify": isVerify(),
    "redirect": isRedirect(),
    "error": hasError(),
  };

  @override
  String toString() {
    return json.encode(toJson());
  }

  Map<String, dynamic> getData() {
    if (!isOk()) {
      return {};
    }
    return messages["data"];
  }

  bool isOk() {
    return code == 200;
  }

  bool hasError() {
    return !isOk();
  }

  bool isRedirect() {
    return code == 302;
  }

  bool isVerify() {
    return code == 401;
  }

  static JsonResponse parseJson(Response<Map<String, dynamic>> response) {
    if (response.statusCode == null ||
        response.statusCode != 200 ||
        response.body == null) {
      Map<String, dynamic> error = {
        'code': response.statusCode ?? 'http_error',
        'message': response.statusText ?? 'unknow error',
      };
      return JsonResponse(code: 500, messages: {"error": error});
    }
    var json = response.body!;
    return JsonResponse(code: json["code"], messages: json["messages"]);
  }
}

enum DataOption { alertWhenFailed, showLoading }

enum RequestMethod { get, post }

class DataService extends GetConnect {
  final Logger logger = Logger('DataService');

  final serverUrl = const String.fromEnvironment(
    'server_url',
    defaultValue: 'http://127.0.0.1:8080',
  );

  @override
  void onInit() {
    httpClient.baseUrl = serverUrl;
    httpClient.timeout = const Duration(seconds: 30);
    super.onInit();
  }

  String getBaseUrl() {
    return httpClient.baseUrl!;
  }

  Future<String> getDeviceId() async {
    final existing = storage().read<String>('playbackId');
    if (existing != null) return existing;
    final random = Random.secure();
    final id =
        List.generate(
          16,
          (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();
    await storage().write('playbackId', id);
    return id;
  }

  Future<JsonResponse> _fetchData(
    RequestMethod method,
    String path,
    Map<String, String> query,
    List<DataOption> options,
  ) async {
    logger.info("_fetchData: $method $path");

    Function cancel = () {};
    if (options.contains(DataOption.showLoading)) {
      cancel = BotToast.showLoading(); //popup a loading toast
    }
    try {
      final response =
          method == RequestMethod.get
              ? await get<Map<String, dynamic>>(path, query: query)
              : await post<Map<String, dynamic>>(path, query);
      final result = JsonResponse.parseJson(response);
      if (result.hasError() && options.contains(DataOption.alertWhenFailed)) {
        BotToast.showText(text: result.errorInfo.$2);
      }
      return result;
    } catch (error) {
      logger.warning('Request failed: $path');
      if (options.contains(DataOption.alertWhenFailed)) {
        BotToast.showText(text: '无法连接 MoodDrive 服务');
      }
      return JsonResponse(
        code: 500,
        messages: {
          'error': {'code': 'network', 'message': 'Request failed'},
        },
      );
    } finally {
      cancel();
    }
  }

  Future<JsonResponse> postData(
    String path,
    Map<String, String> query,
    List<DataOption> options,
  ) async {
    return _fetchData(RequestMethod.post, path, query, options);
  }

  Future<JsonResponse> getData(
    String path,
    Map<String, String> query,
    List<DataOption> options,
  ) async {
    return _fetchData(RequestMethod.get, path, query, options);
  }

  GetStorage storage() {
    return GetStorage("Settings");
  }
}
