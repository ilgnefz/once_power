// class FileInfo({
//   required final String id,
//   required var String name,
//   required var String newName,
//   required var String extension,
//   required var String newExtension,
//   required var String folder,
//   required var String path,
//   var bool checked = true,
// }) {
//   @override
//   String toString() {
//     return 'FileInfo(id: $id, name: $name, newName: $newName, extension: $extension, '
//         'newExtension: $newExtension, folder: $folder, path: $path, checked: $checked)';
//   }

//   @override
//   bool operator ==(Object other) =>
//       identical(this, other) || other is FileInfo && other.id == id;

//   @override
//   int get hashCode => id.hashCode;
// }
import 'package:once_power/src/rust/api/model.dart';

extension FileInfoExtension on FileInfo {
  bool get isDir => fileType == FileType.folder;
  String get fullOldName => isDir || ext.isEmpty ? name : '$name.$ext';
  String get fullNewName =>
      isDir || newExt.isEmpty ? newName : '$newName.$newExt';

  /// 这个文件在网格视图里有没有位置：图片或视频（Rust 按后缀判定类型）。
  ///
  /// 按 [FileType] 判断而不是后缀白名单：svg / avif / psd / heif 这些
  /// 只是缩略图还没实现，不能当成非图片从列表里踢掉。
  /// viewMode 下 list 只保留这类文件，否则两个视图的内容对不上 ——
  /// 用户在 list 里看到、能选中改名的文件，切到 grid 就凭空消失了。
  bool get inGridView =>
      fileType == FileType.image || fileType == FileType.video;
}
