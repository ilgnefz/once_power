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

/// 需要后台生成封面的后缀：Flutter 自带的 Image 解不出来，得走原生解码。
///
/// psd 交给 Rust 的 `psd` crate。avif 已经换成 `flutter_avif` 的
/// `FileAvifImage`，和 svg 一样直接渲染，不进队列。
/// 以后补 heif 解码，往这里加就行，队列和界面都不用改。
const Set<String> coverExtensions = <String>{'psd'};

extension FileInfoExtension on FileInfo {
  bool get isDir => fileType == FileType.folder;
  String get fullOldName => isDir || ext.isEmpty ? name : '$name.$ext';
  String get fullNewName =>
      isDir || newExt.isEmpty ? newName : '$newName.$newExt';

  /// svg 是矢量图：flutter_svg 直接画，不需要（也没法）生成位图封面。
  bool get isSvg => ext.toLowerCase() == 'svg';

  /// avif：Flutter 自带的 Image 读不了，交给 `flutter_avif` 的 ImageProvider
  /// 直接渲染，不走封面队列（同 svg）。
  bool get isAvif => ext.toLowerCase() == 'avif';

  /// 这个文件在网格视图里有没有位置：图片或视频（Rust 按后缀判定类型）。
  ///
  /// 按 [FileType] 判断而不是后缀白名单：svg / avif / psd / heif 这些
  /// 只是缩略图还没实现，不能当成非图片从列表里踢掉。
  /// viewMode 下 list 只保留这类文件，否则两个视图的内容对不上 ——
  /// 用户在 list 里看到、能选中改名的文件，切到 grid 就凭空消失了。
  bool get inGridView =>
      fileType == FileType.image || fileType == FileType.video;

  /// 这个文件要不要走后台封面队列。
  ///
  /// 视频要 fvp 抽帧；psd 要 Rust 解合成图；其余图片（jpg / png / gif /
  /// webp / bmp / avif）和 svg 走各自的原生渲染，不占队列。
  bool get needsCover =>
      fileType == FileType.video || coverExtensions.contains(ext.toLowerCase());
}
