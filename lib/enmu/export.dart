/// 文件名导出格式。旧项目有 CSV / TXT 两种，内容行格式一致，只有
/// 扩展名与 MIME 不同（TXT 用逗号分隔，和 CSV 一样，便于两种表格软件打开）。
enum ExportType { csv, txt }

extension ExportTypeExtension on ExportType {
  String get label {
    switch (this) {
      case ExportType.csv:
        return 'CSV';
      case ExportType.txt:
        return 'TXT';
    }
  }

  String get extension {
    switch (this) {
      case ExportType.csv:
        return 'csv';
      case ExportType.txt:
        return 'txt';
    }
  }

  String get mimeType {
    switch (this) {
      case ExportType.csv:
        return 'text/csv';
      case ExportType.txt:
        return 'text/plain';
    }
  }
}
