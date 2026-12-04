// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'thumbnail.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 视频封面的字节，按文件 id 存。
///
/// 单独放一个 provider，而不是写回 `FileInfo.visual` 再 `state = ...`：
///
/// - 生成队列是一张一张出结果的，每出一张就替换整份文件列表，会让整个列表
///   重建一次——几百个视频就是几百次全量重建，滚动时肉眼可见地卡；
/// - 这里按 id 存，`VideoView` 用 `select` 只订阅自己那一条，一张封面落地
///   只重建那一格。
///
/// `FileInfo.visual.thumbnail` 仍然会写（生成队列靠它判断「这张已经出过了」），
/// 只是不再由它触发重建。
///
/// `keepAlive` 必须开：封面是按 id 攒的内存缓存，跟着 widget 生命周期销毁
/// 的话，滚动出视野再滚回来就要从磁盘重新读一遍。

@ProviderFor(VideoThumbnails)
final videoThumbnailsProvider = VideoThumbnailsProvider._();

/// 视频封面的字节，按文件 id 存。
///
/// 单独放一个 provider，而不是写回 `FileInfo.visual` 再 `state = ...`：
///
/// - 生成队列是一张一张出结果的，每出一张就替换整份文件列表，会让整个列表
///   重建一次——几百个视频就是几百次全量重建，滚动时肉眼可见地卡；
/// - 这里按 id 存，`VideoView` 用 `select` 只订阅自己那一条，一张封面落地
///   只重建那一格。
///
/// `FileInfo.visual.thumbnail` 仍然会写（生成队列靠它判断「这张已经出过了」），
/// 只是不再由它触发重建。
///
/// `keepAlive` 必须开：封面是按 id 攒的内存缓存，跟着 widget 生命周期销毁
/// 的话，滚动出视野再滚回来就要从磁盘重新读一遍。
final class VideoThumbnailsProvider
    extends $NotifierProvider<VideoThumbnails, Map<String, Uint8List>> {
  /// 视频封面的字节，按文件 id 存。
  ///
  /// 单独放一个 provider，而不是写回 `FileInfo.visual` 再 `state = ...`：
  ///
  /// - 生成队列是一张一张出结果的，每出一张就替换整份文件列表，会让整个列表
  ///   重建一次——几百个视频就是几百次全量重建，滚动时肉眼可见地卡；
  /// - 这里按 id 存，`VideoView` 用 `select` 只订阅自己那一条，一张封面落地
  ///   只重建那一格。
  ///
  /// `FileInfo.visual.thumbnail` 仍然会写（生成队列靠它判断「这张已经出过了」），
  /// 只是不再由它触发重建。
  ///
  /// `keepAlive` 必须开：封面是按 id 攒的内存缓存，跟着 widget 生命周期销毁
  /// 的话，滚动出视野再滚回来就要从磁盘重新读一遍。
  VideoThumbnailsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoThumbnailsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoThumbnailsHash();

  @$internal
  @override
  VideoThumbnails create() => VideoThumbnails();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, Uint8List> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, Uint8List>>(value),
    );
  }
}

String _$videoThumbnailsHash() => r'584a5d6b94e048fc0b7e3c5a99ecea5acd8d0d62';

/// 视频封面的字节，按文件 id 存。
///
/// 单独放一个 provider，而不是写回 `FileInfo.visual` 再 `state = ...`：
///
/// - 生成队列是一张一张出结果的，每出一张就替换整份文件列表，会让整个列表
///   重建一次——几百个视频就是几百次全量重建，滚动时肉眼可见地卡；
/// - 这里按 id 存，`VideoView` 用 `select` 只订阅自己那一条，一张封面落地
///   只重建那一格。
///
/// `FileInfo.visual.thumbnail` 仍然会写（生成队列靠它判断「这张已经出过了」），
/// 只是不再由它触发重建。
///
/// `keepAlive` 必须开：封面是按 id 攒的内存缓存，跟着 widget 生命周期销毁
/// 的话，滚动出视野再滚回来就要从磁盘重新读一遍。

abstract class _$VideoThumbnails extends $Notifier<Map<String, Uint8List>> {
  Map<String, Uint8List> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<Map<String, Uint8List>, Map<String, Uint8List>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, Uint8List>, Map<String, Uint8List>>,
              Map<String, Uint8List>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
