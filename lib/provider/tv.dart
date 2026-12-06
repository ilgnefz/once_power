import 'package:flutter/foundation.dart';
import 'package:once_power/core/tv/tv.dart';
import 'package:once_power/core/tv/tv_mix.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tv.g.dart';

/// 影视视图里用户手动调过的分组状态。
///
/// 分组本身是按文件名解析出来的（[buildTVGroups]），可这几件事解析算不出来，
/// 只能记下来：拖动文件夹换顺序、把文件拖进别的分组、把某个分组清空后还要
/// 保留（不自动删掉，将来还能往里手动加文件 / 建自定义文件夹）。它只在影视
/// 视图里生效，不写 `file.group` —— 那是用户自己的分组，跟这里是两套东西。
@immutable
class TVLayout {
  const TVLayout({
    this.order = const <String>[],
    this.moved = const <String, String>{},
    this.kept = const <String>[],
    this.renamed = const <String, String>{},
    this.kinds = const <String, TVKind>{},
  });

  /// 分组 id 的先后。没列到的（新出现的分组）接在后面。
  final List<String> order;

  /// 文件 id → 被拖到的分组 id。
  final Map<String, String> moved;

  /// 被清空后仍要保留的分组 id：里面的文件都被拖走 / 删光后，这个分组也不
  /// 会从列表里消失，留一个空文件夹占位（标题和图标从 id 还原），等以后再加
  /// 文件进去，或者用户手动建自定义分组。
  final List<String> kept;

  /// 分组 id → 用户改过的名字。点编辑图标改分组名，只改显示、不动解析结果
  /// （下次扫描 / 重新解析时文件仍按文件名归回原组）。
  final Map<String, String> renamed;

  /// 分组 id → 用户手动指定的类型。解析不出来的「其他视频」改成剧集 / 电影
  /// 之后就能进侧边栏查资料了。
  final Map<String, TVKind> kinds;

  @override
  bool operator ==(Object other) =>
      other is TVLayout &&
      listEquals(other.order, order) &&
      mapEquals(other.moved, moved) &&
      listEquals(other.kept, kept) &&
      mapEquals(other.renamed, renamed) &&
      mapEquals(other.kinds, kinds);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(order),
    Object.hashAllUnordered(moved.entries),
    Object.hashAll(kept),
    Object.hashAllUnordered(renamed.entries),
    Object.hashAllUnordered(kinds.entries),
  );
}

/// 拖动 / 改名 / 保留空组的结果，跟着**这一批视频**走，只活在内存里。
///
/// 不落盘是有意的：改名、顺序、空分组这些只在「当前这批文件」里才有意义
/// （分组 id 是「类别|标题|季」拼的，「其他视频」这种 id 还固定不变），存到
/// 磁盘上就会跟着到下批视频、甚至重启之后——删干净列表、重新拖一批进来，
/// 名字还是上一批的。列表一清空就整份丢掉，重启自然也没有。
///
/// 用 keepAlive 是因为它跟「文件列表」而不是某个 widget 绑定：影视视图一卸载
/// 就清空的话，用户切去改个日期再回来，刚拖好的顺序就白排了。
@Riverpod(keepAlive: true)
class TvGroupLayout extends _$TvGroupLayout {
  @override
  TVLayout build() {
    // 列表被清空 = 上一批视频已经走了：顺序 / 改名 / 保留的空组全部作废。
    // 别处直接 `clear()` 的路径（不只 `clearList`）也靠这一层兜住。
    ref.listen<List<FileInfo>>(fileListProvider, (_, List<FileInfo> next) {
      if (next.isNotEmpty) return;
      if (state == const TVLayout()) return;
      state = const TVLayout();
    });
    return const TVLayout();
  }

  void apply(TVLayout layout) => state = layout;

  /// 丢掉整份布局（顺序 / 改名 / 保留的空组）：清空文件列表时调用。
  void reset() => state = const TVLayout();

  /// 编辑图标一次保存「显示名 + 类型」。空名字等于恢复解析出的原名；
  /// 类型选回解析出来的那一类时移除覆盖。
  void update(String id, String name, TVKind kind, TVKind parsedKind) {
    final Map<String, String> names = <String, String>{...state.renamed};
    if (name.trim().isEmpty) {
      names.remove(id);
    } else {
      names[id] = normalizeTVNameRule(name);
    }
    final Map<String, TVKind> kinds = <String, TVKind>{...state.kinds};
    if (kind == parsedKind) {
      kinds.remove(id);
    } else {
      kinds[id] = kind;
    }
    state = TVLayout(
      order: state.order,
      moved: state.moved,
      kept: state.kept,
      renamed: names,
      kinds: kinds,
    );
  }

  /// 只改名字（保留类型覆盖）。
  void rename(String id, String name) {
    final Map<String, String> next = <String, String>{...state.renamed};
    if (name.trim().isEmpty) {
      next.remove(id);
    } else {
      next[id] = name.trim();
    }
    state = TVLayout(
      order: state.order,
      moved: state.moved,
      kept: state.kept,
      renamed: next,
      kinds: state.kinds,
    );
  }

  /// 新建一个空分组：名字和类型由弹窗给，类型默认「其他」。
  ///
  /// [existing] 是当前已经在显示的分组 id，由调用方从 `tvGroupsProvider` 取
  /// **传进来**。不在这里自己 read：`tvGroupsProvider` 本身就 watch 本
  /// provider，从内部再读它会形成循环依赖，Riverpod 直接抛
  /// `CircularDependencyError`。
  ///
  /// 返回新分组的 id；同名同季的组已经存在时返回 null，由调用方提示。
  String? add(String name, TVKind kind, {required Iterable<String> existing}) {
    final String? id = newTVGroupId(name, kind);
    if (id == null) return null;
    if (existing.contains(id) || state.kept.contains(id)) return null;
    // 不动 `order`：保留的空组本来就接在有文件的组后面（见 `buildTVGroups`
    // 里先收文件、再补 kept 的那一段），写进去反而会让新组排到最前面。
    state = TVLayout(
      order: state.order,
      moved: state.moved,
      kept: <String>[...state.kept, id],
      renamed: state.renamed,
      kinds: state.kinds,
    );
    return id;
  }

  /// 按每季 N 集拆分一组：只改这一组里文件的归属，其他组拖好的位置原样保留。
  /// [moves] 由 [buildSeasonMoves] 算好。原组的文件被搬空后会自动消失，
  /// 提示也跟着消失——不需要再清 `kept` / `renamed`。
  void splitSeasons(Map<String, String> moves) {
    if (moves.isEmpty) return;
    state = TVLayout(
      order: state.order,
      moved: <String, String>{...state.moved, ...moves},
      kept: state.kept,
      renamed: state.renamed,
      kinds: state.kinds,
    );
  }
}

/// 当前的分组结果：文件名解析 + 用户拖出来的顺序 / 改派 / 保留的空分组。
///
/// 跟着 [sortListProvider] 走而不是 [fileListProvider]：用户选了「名称升序」
/// 就该按名称排出来的先后分组（同一部剧的集数也就顺了）。
@riverpod
List<TVGroup> tvGroups(Ref ref) {
  final TVLayout layout = ref.watch(tvGroupLayoutProvider);
  final List<FileInfo> files = ref.watch(sortListProvider);
  // 整个列表都空了，就别再摆「清空后保留」的空分组：那些 id 只在同一批视频里
  // 有意义，用户看到的就是「删干净了还留着一堆旧组」。
  final List<String> kept = files.isEmpty ? const <String>[] : layout.kept;
  return buildTVGroups(
    files,
    order: layout.order,
    moved: layout.moved,
    kept: kept,
    renamed: layout.renamed,
    kinds: layout.kinds,
  );
}

/// 疑似「几季混放在一个文件夹里」的分组。
///
/// 只给分组标题栏加一个提示入口，不会自动改分组。用户确认拆分后写进
/// `TVLayout.moved`，这个 provider 会跟着重算，原组消失后提示自然没了。
@riverpod
List<TVMixHint> tvMixHints(Ref ref) {
  final List<TVGroup> groups = ref.watch(tvGroupsProvider);
  final List<TVMixHint> hints = <TVMixHint>[];
  for (final TVGroup group in groups) {
    final TVMixHint? hint = detectMixedSeason(group);
    if (hint != null) hints.add(hint);
  }
  return hints;
}

/// 某个分组**此刻**的显示名。
///
/// 影视视图之外要用分组名（`TVAction` 里按名字去 TMDB 查资料、通知卡里报
/// 进度）就走这个：`ref.watch(tvGroupNameProvider(id))` 会跟着改名 / 重新分组
/// 一起刷新。别用 `ref.read(tvGroupsProvider)` 抓一份快照——改名之后那份就
/// 过期了，查出来的还是旧名字。
@riverpod
String tvGroupName(Ref ref, String id) {
  for (final TVGroup group in ref.watch(tvGroupsProvider)) {
    if (group.id == id) return group.label;
  }
  // 分组已经没了（文件被删光 / 换了批）：从 id 或用户填过的规则拼回来。
  final String? renamed = ref.watch(tvGroupLayoutProvider).renamed[id];
  if (renamed != null && renamed.trim().isNotEmpty) {
    return parseTVNameRule(renamed)?.title ?? renamed;
  }
  return TVGroup.fromId(id)?.label ?? id;
}
