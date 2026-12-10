import '../entity/file_temp.dart';
import 'ApiClient.dart';

class FileTempApi {
  FileTempApi._();

  static const String _basePath = '/api/file-temp';

  /// 查询打印模板列表（默认仅查询纸箱标签 type=1）。
  static Future<List<FileTemp>> list({int? type = 1}) async {
    final dynamic res = await ApiClient.instance.get(
      _basePath,
      queryParameters: type == null ? null : {'type': type},
    );
    return FileTemp.listFromDynamic(res);
  }
}
