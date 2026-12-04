// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'address.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 坐标 → 地址的取数队列。
///
/// **什么时候取**：只在真要用到地址的地方取，扫描时不预取。
/// - 鼠标停在某个文件上看详情：查这一张的坐标；
/// - 重命名的高级菜单里勾了「位置」：查当前列表里有坐标的照片。
///
/// 扫描时就批量查的话，一个几千张照片的目录会一次花掉个人 Key 一天的额度
/// （逆地理编码 5000 次/日、并发 3 次/秒），而绝大多数文件用户根本不会看。
///
/// 同一坐标只请求一次（含跨重启，见 [addressCache]）；请求串行 + 间隔，
/// 失败的坐标在同一次运行里不再重试 —— 没网或超额时，「每敲一个键就
/// 重发一轮请求」比不查更糟。
///
/// 状态里只放**当前服务商**的地址：换服务商时措辞会变，见 [switchService]。
///
/// `keepAlive` 必须开：队列、已排队集合、失败记录、当前语言都挂在 notifier
/// 的实例字段上，autoDispose 一旦被销毁（最后一个悬浮提示关掉）就全丢，用户
/// 再悬停一次又整轮重来，白烧额度。

@ProviderFor(AddressLookup)
final addressLookupProvider = AddressLookupProvider._();

/// 坐标 → 地址的取数队列。
///
/// **什么时候取**：只在真要用到地址的地方取，扫描时不预取。
/// - 鼠标停在某个文件上看详情：查这一张的坐标；
/// - 重命名的高级菜单里勾了「位置」：查当前列表里有坐标的照片。
///
/// 扫描时就批量查的话，一个几千张照片的目录会一次花掉个人 Key 一天的额度
/// （逆地理编码 5000 次/日、并发 3 次/秒），而绝大多数文件用户根本不会看。
///
/// 同一坐标只请求一次（含跨重启，见 [addressCache]）；请求串行 + 间隔，
/// 失败的坐标在同一次运行里不再重试 —— 没网或超额时，「每敲一个键就
/// 重发一轮请求」比不查更糟。
///
/// 状态里只放**当前服务商**的地址：换服务商时措辞会变，见 [switchService]。
///
/// `keepAlive` 必须开：队列、已排队集合、失败记录、当前语言都挂在 notifier
/// 的实例字段上，autoDispose 一旦被销毁（最后一个悬浮提示关掉）就全丢，用户
/// 再悬停一次又整轮重来，白烧额度。
final class AddressLookupProvider
    extends $NotifierProvider<AddressLookup, AddressMap> {
  /// 坐标 → 地址的取数队列。
  ///
  /// **什么时候取**：只在真要用到地址的地方取，扫描时不预取。
  /// - 鼠标停在某个文件上看详情：查这一张的坐标；
  /// - 重命名的高级菜单里勾了「位置」：查当前列表里有坐标的照片。
  ///
  /// 扫描时就批量查的话，一个几千张照片的目录会一次花掉个人 Key 一天的额度
  /// （逆地理编码 5000 次/日、并发 3 次/秒），而绝大多数文件用户根本不会看。
  ///
  /// 同一坐标只请求一次（含跨重启，见 [addressCache]）；请求串行 + 间隔，
  /// 失败的坐标在同一次运行里不再重试 —— 没网或超额时，「每敲一个键就
  /// 重发一轮请求」比不查更糟。
  ///
  /// 状态里只放**当前服务商**的地址：换服务商时措辞会变，见 [switchService]。
  ///
  /// `keepAlive` 必须开：队列、已排队集合、失败记录、当前语言都挂在 notifier
  /// 的实例字段上，autoDispose 一旦被销毁（最后一个悬浮提示关掉）就全丢，用户
  /// 再悬停一次又整轮重来，白烧额度。
  AddressLookupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'addressLookupProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$addressLookupHash();

  @$internal
  @override
  AddressLookup create() => AddressLookup();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AddressMap value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AddressMap>(value),
    );
  }
}

String _$addressLookupHash() => r'dc32c203ff0b6275b30ca7b5594d4508b97360ea';

/// 坐标 → 地址的取数队列。
///
/// **什么时候取**：只在真要用到地址的地方取，扫描时不预取。
/// - 鼠标停在某个文件上看详情：查这一张的坐标；
/// - 重命名的高级菜单里勾了「位置」：查当前列表里有坐标的照片。
///
/// 扫描时就批量查的话，一个几千张照片的目录会一次花掉个人 Key 一天的额度
/// （逆地理编码 5000 次/日、并发 3 次/秒），而绝大多数文件用户根本不会看。
///
/// 同一坐标只请求一次（含跨重启，见 [addressCache]）；请求串行 + 间隔，
/// 失败的坐标在同一次运行里不再重试 —— 没网或超额时，「每敲一个键就
/// 重发一轮请求」比不查更糟。
///
/// 状态里只放**当前服务商**的地址：换服务商时措辞会变，见 [switchService]。
///
/// `keepAlive` 必须开：队列、已排队集合、失败记录、当前语言都挂在 notifier
/// 的实例字段上，autoDispose 一旦被销毁（最后一个悬浮提示关掉）就全丢，用户
/// 再悬停一次又整轮重来，白烧额度。

abstract class _$AddressLookup extends $Notifier<AddressMap> {
  AddressMap build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AddressMap, AddressMap>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AddressMap, AddressMap>,
              AddressMap,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
