import 'dart:async';
import 'dart:collection';

import 'package:once_power/core/address.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/enmu/add.dart';
import 'package:once_power/enmu/map.dart';
import 'package:once_power/model/advance.dart';
import 'package:once_power/network/address.dart';
import 'package:once_power/provider/advance.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'address.g.dart';

/// 坐标键（见 [coordinateKey]）→ 地址。
typedef AddressMap = Map<String, String>;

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
@Riverpod(keepAlive: true)
class AddressLookup extends _$AddressLookup {
  /// 等待请求的坐标。UI 线程里排队，[reverseGeocode] 串行消费。
  final Queue<_Point> _pending = Queue<_Point>();

  /// 排过队的坐标：悬停时 tooltip 会 build 很多遍，不能重复入队。
  final Set<String> _queued = <String>{};

  /// 查过但失败的坐标，本次运行内不再试。
  final Set<String> _failed = <String>{};

  bool _running = false;

  /// 状态里那份地址的语言。界面切了语言要换成另一层缓存。
  String _language = addressLanguage();

  @override
  AddressMap build() {
    ref.onDispose(() {
      _pending.clear();
      _queued.clear();
    });
    // 从磁盘缓存起底：重启后同一个地点不再请求。
    _language = addressLanguage();
    return _fromCache(currentMapService());
  }

  /// 需要一张照片的地址（悬停看详情时调）。
  void request(PhotoMetaInfo photo) {
    // 没填 Key 就不排队：每次悬停都白试一遍，还多一次存储读。
    if (!hasMapKey()) return;
    _syncLanguage();
    _enqueue(photo);
  }

  /// 一批文件的地址（重命名用到「位置」时调）。只挑勾选了的照片。
  ///
  /// 每次重算名字都会走这里，所以 Key 只读一遍 —— 几千个文件逐个读一次
  /// 存储没必要。
  void requestAll(Iterable<FileInfo> files) {
    if (!hasMapKey()) return;
    _syncLanguage();
    for (final FileInfo file in files) {
      if (!file.checked) continue;
      final MetaInfo? meta = file.meta;
      if (meta is MetaInfo_Photo) _enqueue(meta.photo);
    }
  }

  void _enqueue(PhotoMetaInfo photo) {
    final ({double longitude, double latitude})? point = photoCoordinate(photo);
    if (point == null) return;
    final String key = coordinateKey(point.longitude, point.latitude);
    if (state.containsKey(key) ||
        _queued.contains(key) ||
        _failed.contains(key)) {
      return;
    }
    _queued.add(key);
    _pending.add((
      key: key,
      service: currentMapService(),
      language: _language,
      longitude: point.longitude,
      latitude: point.latitude,
    ));
    unawaited(_drain());
  }

  /// 设置页换了 Key：之前失败的坐标值得用新 Key 再试一次。
  void resetFailures() => _failed.clear();

  /// 设置页换了服务商：丢掉排队中的请求和失败记录，换成新服务商的缓存。
  ///
  /// 每个服务商的地址措辞不一样（「…邯郸路复旦大学」vs「…邯郸路 220 号」），
  /// 列表里显示的那一份要跟着换，否则用户会以为 Key 没生效。
  void switchService(MapService service) {
    _syncLanguage();
    _pending.clear();
    _queued.clear();
    _failed.clear();
    state = _fromCache(service);
  }

  /// 界面换了语言：腾讯返回的地址会跟着变成另一种语言，换成那一层缓存。
  ///
  /// 由设置页在切语言时调用（此时存储里已经是新语言，但这里显式传进来，
  /// 不依赖写入的先后顺序）。
  void switchLanguage(String language) {
    if (language == _language) return;
    _language = language;
    _pending.clear();
    _queued.clear();
    _failed.clear();
    state = _fromCache(currentMapService());
  }

  /// 界面语言变了但没走设置页（理论上没有）：就地换一层，免得一直读错。
  void _syncLanguage() {
    final String language = addressLanguage();
    if (language == _language) return;
    switchLanguage(language);
  }

  /// 设置页验证成功：刚记下的那条并进内存，不用等下次悬停。
  void reload() {
    if (!ref.mounted) return;
    _syncLanguage();
    state = _fromCache(currentMapService());
  }

  /// 清空已解析的地址（设置页的「清除地址缓存」）。
  ///
  /// 只清结果，不清排队中的请求：那几条回来会重新填进来，没什么副作用。
  void clear() {
    _failed.clear();
    state = <String, String>{};
  }

  Future<void> _drain() async {
    if (_running) return;
    _running = true;
    bool resolved = false;
    try {
      while (_pending.isNotEmpty) {
        final _Point point = _pending.removeFirst();
        final AddressResult result = await reverseGeocode(
          longitude: point.longitude,
          latitude: point.latitude,
          service: point.service,
          language: point.language,
        );
        _queued.remove(point.key);
        if (!ref.mounted) break;
        if (result.isOk) {
          rememberAddress(
            point.service,
            point.key,
            result.address!,
            language: point.language,
          );
          // 排队期间用户换了服务商或语言：结果照旧存起来，但不要塞进当前状态。
          if (point.service == currentMapService() &&
              point.language == _language) {
            state = <String, String>{...state, point.key: result.address!};
            resolved = true;
          }
        } else {
          _failed.add(point.key);
        }
        // 各家额度不一样（Nominatim 只给 1 次/秒），串行再按服务商留间隔。
        if (_pending.isNotEmpty) {
          await Future<void>.delayed(point.service.requestInterval);
        }
      }
    } finally {
      _running = false;
    }
    if (!resolved || !ref.mounted) return;
    // 刚才那批名字里用的还是经纬度，换成地址再算一遍。
    if (_renameUsesLocation() && ref.read(fileListProvider).isNotEmpty) {
      updateNameBy(ref.container);
    }
  }

  /// 当前服务商 + 当前语言在缓存里的那一层：坐标 → 地址。
  AddressMap _fromCache(MapService service) =>
      cachedAddresses(service, language: _language);

  /// 高级菜单里有没有勾选的「添加 → 元数据 → 位置」。
  bool _renameUsesLocation() => ref
      .read(advanceMenuListProvider)
      .any(
        (AdvanceMenuModel menu) =>
            menu.checked &&
            menu is AdvanceMenuAdd &&
            menu.mode == AddMode.meta &&
            menu.meta.type == MetaDataType.location,
      );
}

typedef _Point = ({
  String key,
  MapService service,
  String language,
  double longitude,
  double latitude,
});
