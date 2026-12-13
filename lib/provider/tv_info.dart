import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:once_power/core/tv/tv_info_cache.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/enmu/tv.dart';
import 'package:once_power/enmu/tv_info.dart';
import 'package:once_power/model/tv.dart';
import 'package:once_power/model/tv_info.dart';
import 'package:once_power/network/tv.dart';
import 'package:once_power/provider/file.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/provider/tv.dart';
import 'package:once_power/src/rust/api/model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tv_info.g.dart';

/// 一个分组查到的东西：候选列表 + 用户选了哪一条。
@immutable
class TVInfoState {
  const TVInfoState({
    this.loading = false,
    this.fetched = false,
    this.error,
    this.detailError,
    this.items = const <TVInfo>[],
    this.selected = 0,
    this.fallback,
    this.query,
  });

  final bool loading;

  /// 查过没有：用来区分「还没点获取」和「查了但一条都没有」。
  final bool fetched;

  final String? error;

  /// 候选有了、但每集标题没取到时的原因（HTTP 404 / 超时 / 限流）。
  ///
  /// 和 [error] 分开：候选还在、还能选，只是新名字里少了每集标题。不显示出来
  /// 的话用户只看到「怎么没集名」，完全无从下手。
  final String? detailError;
  final List<TVInfo> items;

  /// 选中的是第几条，默认 0 = 第一条（来源的相关度排序已经把最可能的放前面）。
  final int selected;

  /// 电影原名没结果、拆掉尾号重试时的说明；列表据此提示用户自己挑第几部。
  final ({String original, String title, int part})? fallback;

  /// 这一批候选是用什么词搜出来的——只有用户手动搜过才有值。
  ///
  /// 自动查询走的是分组解析出来的片名，界面上不用再提示一遍；手动搜过之后
  /// 候选和组名对不上，得让用户知道现在看的是「按 xx 搜」的结果。
  final String? query;

  /// 此刻选中的那一条；没查 / 没结果 / 下标越界都是 null。
  TVInfo? get current =>
      selected >= 0 && selected < items.length ? items[selected] : null;
}

/// 每个分组查到的影视资料和选中项，跟着**这一批视频**活在内存里。
///
/// 这里不存分组名 / 选中项：那些是这一批文件的状态，存下来只会把上一批的
/// 片名套到新拖进来的文件上。持久化的只有查询候选和详情两份缓存（见
/// [readTVInfoCache] / [readTVInfoDetail]），跟内存态分开。
@Riverpod(keepAlive: true)
class TvInfoGroups extends _$TvInfoGroups {
  /// 同一个「来源|语言|类型|id|季」的详情只补一次，避免连点几下重复请求。
  final Set<String> _detailInFlight = <String>{};

  /// 缓存里的详情是「有资料但没集名」的，已经补过一次就别再来回请求。
  final Set<String> _detailRetried = <String>{};

  @override
  Map<String, TVInfoState> build() {
    ref.listen<List<FileInfo>>(fileListProvider, (_, List<FileInfo> next) {
      if (next.isNotEmpty || state.isEmpty) return;
      state = const <String, TVInfoState>{};
    });
    return const <String, TVInfoState>{};
  }

  TVInfoState stateOf(String groupId) => state[groupId] ?? const TVInfoState();

  /// 点「获取」：先看本地缓存，命中就直接用，没命中才发请求。
  ///
  /// 缓存键含分组 id（类别|片名|季），同剧不同季各存各的；语言/来源也各存
  /// 一份。没查到的错误不缓存，下次还能重试。请求一条一条串着发，来源不会
  /// 因为并发被限流。
  Future<void> fetchAll(List<TVGroup> groups) async {
    final List<TVGroup> targets = <TVGroup>[
      for (final TVGroup group in groups)
        if (group.kind.tmdbMedia != null) group,
    ];
    if (targets.isEmpty) return;

    final String? key = tvInfoKey();
    final String language = currentTVInfoLanguage();
    final Map<String, List<TVInfo>> cached = <String, List<TVInfo>>{};

    for (final TVGroup group in targets) {
      final List<TVInfo>? hits = readTVInfoCache(group, language: language);
      if (hits != null) {
        cached[group.id] = hits;
        _write(group.id, TVInfoState(fetched: true, items: hits));
        // 候选一到就把名字改上，别等这一组（或后面各组）的详情请求：
        // 片名 / 年份 / 原名已经在候选里了，先看得到文件名变化，集标题
        // 等详情回来再补一次。
        if (ref.read(isTVModeProvider)) updateNameBy(ref.container);
        if (hits.isNotEmpty) await _ensureDetail(group, hits.first);
        continue;
      }
      // 没命中：先标成查询中，侧边栏立刻有反馈，不用等第一条回来。
      final TVInfoState prev = stateOf(group.id);
      _write(
        group.id,
        TVInfoState(
          loading: true,
          fetched: true,
          items: prev.items,
          selected: prev.selected,
        ),
      );
    }

    for (final TVGroup group in targets) {
      if (cached.containsKey(group.id)) continue;
      if (key == null) {
        _write(group.id, const TVInfoState(fetched: true, error: 'NO_KEY'));
        continue;
      }
      final TVInfoSearch result = await searchTVInfo(
        group,
        key: key,
        language: language,
      );
      if (result.isOk) {
        await writeTVInfoCache(group, result.items, language: language);
        _write(
          group.id,
          TVInfoState(
            fetched: true,
            items: result.items,
            fallback: result.fallback,
          ),
        );
        // 候选已到位：先把名字改上，让用户立刻看到变化，不必等这一组
        // （以及后面各组）的详情请求串行跑完。集标题要等详情，回来后
        // _ensureDetail 会再改一次补上。
        if (ref.read(isTVModeProvider)) updateNameBy(ref.container);
        if (result.items.isNotEmpty) {
          await _ensureDetail(group, result.items.first);
        }
      } else {
        _write(group.id, TVInfoState(fetched: true, error: result.error));
      }
    }
    // 收尾再统一改一次：详情失败 / 无候选的组这时也用最终状态定稿。
    if (ref.read(isTVModeProvider)) updateNameBy(ref.container);
  }

  /// 选中某一组的第几条；下标越界直接忽略。
  void select(String groupId, int index) {
    final TVInfoState current = stateOf(groupId);
    if (index < 0 || index >= current.items.length) return;
    _write(
      groupId,
      TVInfoState(
        fetched: current.fetched,
        error: current.error,
        items: current.items,
        selected: index,
        fallback: current.fallback,
        query: current.query,
      ),
    );
    // 换选中的是一部剧时，顺手把它的季详情补进缓存。用当前分组而不是从 id
    // 还原：用户把「其他视频」改成电影 / 剧集之后，id 里还是旧类型。
    for (final TVGroup group in ref.read(tvGroupsProvider)) {
      if (group.id != groupId) continue;
      unawaited(_ensureDetail(group, current.items[index]));
      break;
    }
    if (ref.read(isTVModeProvider)) updateNameBy(ref.container);
  }

  /// 用户自己填词重搜这一组：候选整体换成这次的结果。
  ///
  /// 和 [fetchAll] 只差搜索词——它用分组解析出来的片名，这里用用户输入的。
  /// 结果照常写进这个分组的缓存：用户既然指定了这个词，下次点「获取」就该
  /// 继续看到这一份，而不是被改回解析名再搜一遍。
  ///
  /// 失败时把上一轮的候选留着：搜错了字不该把已经挑好的结果抹掉。
  Future<void> search(String groupId, String title) async {
    final String query = title.trim();
    if (query.isEmpty) return;
    TVGroup? target;
    for (final TVGroup group in ref.read(tvGroupsProvider)) {
      if (group.id != groupId) continue;
      target = group;
      break;
    }
    final TVGroup? group = target;
    if (group == null) return;

    final TVInfoState prev = stateOf(groupId);
    // 先标成查询中并保留旧候选：界面上立刻有反馈，不用等请求回来。
    _write(
      groupId,
      TVInfoState(
        loading: true,
        fetched: true,
        items: prev.items,
        selected: prev.selected,
        query: query,
      ),
    );

    final String? key = tvInfoKey();
    final String language = currentTVInfoLanguage();
    if (key == null) {
      _write(
        groupId,
        TVInfoState(
          fetched: true,
          error: 'NO_KEY',
          items: prev.items,
          selected: prev.selected,
          query: query,
        ),
      );
      return;
    }

    final TVInfoSearch result = await searchTVInfo(
      group,
      key: key,
      language: language,
      title: query,
    );
    if (result.isOk) {
      await writeTVInfoCache(group, result.items, language: language);
      _write(
        groupId,
        TVInfoState(
          fetched: true,
          items: result.items,
          fallback: result.fallback,
          query: query,
        ),
      );
      if (result.items.isNotEmpty) {
        await _ensureDetail(group, result.items.first);
      }
    } else {
      _write(
        groupId,
        TVInfoState(
          fetched: true,
          error: result.error,
          items: prev.items,
          selected: prev.selected,
          query: query,
        ),
      );
    }
    if (ref.read(isTVModeProvider)) updateNameBy(ref.container);
  }

  /// 选中的候选没有详情缓存时才补一次请求。
  ///
  /// 需不需要请求由各后端决定：TMDB 电影直接用候选、不发请求；OMDb 电影要
  /// 多查一次才有简介。所以这里不替它们判断 Key，传下去让后端处理。
  Future<void> _ensureDetail(TVGroup group, TVInfo candidate) async {
    if (group.kind == TVKind.other) return;
    final String lang = currentTVInfoLanguage();
    final String flightKey = tvInfoDetailCacheKey(
      candidate.id,
      group.kind,
      group.season,
      language: lang,
    );
    final TVInfoDetail? cached = readTVInfoDetail(
      candidate.id,
      group.kind,
      group.season,
      language: lang,
    );
    // 缓存命中有两种：正常的直接返回；剧集却一条集名都没有的（早前的请求
    // 拿到空季 / 老版本写下的），再补一次，补过就别再纠缠。
    final bool missingEpisodes =
        cached != null && cached.episodes.isEmpty && group.kind != TVKind.movie;
    if (cached != null && !missingEpisodes) return;
    if (missingEpisodes && _detailRetried.contains(flightKey)) return;
    if (_detailInFlight.contains(flightKey)) return;

    _detailInFlight.add(flightKey);
    try {
      final TVInfoDetailSearch result = await fetchTVInfoDetail(
        candidate,
        kind: group.kind,
        season: group.season,
        key: tvInfoKey(),
        language: lang,
      );
      if (result.isOk && result.detail != null) {
        // 键按分组的季存：某季不存在时后端会退到第 1 季，详情里记的季和分组
        // 季号就不是一回事了，按详情自己的季存会让读取端（用分组季）扑空。
        await writeTVInfoDetail(
          result.detail!,
          season: group.season,
          language: lang,
        );
        // 请求成功但这一季没有分集（校名成了电影、特别篇、或来源不给集名）：
        // 也算没取到，否则用户只看到名字里缺集名却完全没有提示。
        final bool noEpisodes =
            result.detail!.episodes.isEmpty && group.kind != TVKind.movie;
        _setDetailError(group.id, noEpisodes ? 'NO_EPISODES' : null);
        // 集名刚到，影视模式的新名字也要跟着刷新。
        if (ref.read(isTVModeProvider)) updateNameBy(ref.container);
      } else {
        // 候选还在、还能选，只是新名字里会少每集标题。把原因带给界面，
        // 否则用户只看到「怎么没集名」。
        _setDetailError(group.id, result.error ?? 'NO_DETAIL');
      }
    } finally {
      _detailInFlight.remove(flightKey);
      if (missingEpisodes) _detailRetried.add(flightKey);
    }
  }

  /// 只改详情那一格错误，别把候选 / 选中项一起冲掉。
  void _setDetailError(String groupId, String? error) {
    final TVInfoState current = stateOf(groupId);
    if (current.detailError == error) return;
    _write(
      groupId,
      TVInfoState(
        loading: current.loading,
        fetched: current.fetched,
        error: current.error,
        detailError: error,
        items: current.items,
        selected: current.selected,
        fallback: current.fallback,
        query: current.query,
      ),
    );
  }

  /// 此刻选中项对应的完整资料（标题 / 类型 / 季 / 集 / 日期 / 年份）。
  ///
  /// 类型 / 季允许调用方传当前分组的值：用户把「其他视频」改成电影之后，id
  /// 还是 `other|...`，不能拿 id 里那套旧类型去查缓存。
  TVInfoDetail? detailOf(String groupId, {TVKind? kind, int? season}) {
    final TVInfo? current = stateOf(groupId).current;
    if (current == null) return null;
    final TVGroup? parsed = TVGroup.fromId(groupId);
    return readTVInfoDetail(
      current.id,
      kind ?? parsed?.kind ?? TVKind.other,
      season ?? parsed?.season ?? 0,
    );
  }

  void _write(String groupId, TVInfoState next) {
    state = <String, TVInfoState>{...state, groupId: next};
  }
}

/// 某组此刻选中的那一条；没查 / 没选是 null。
///
/// 影视视图之外要拿这个结果（比如把选中条目的片名写回文件名）就走它，
/// 别 `read` 一份快照——用户改选之后那份就过期了。
@riverpod
TVInfo? selectedTVInfo(Ref ref, String groupId) =>
    ref.watch(tvInfoGroupsProvider)[groupId]?.current;

/// 影视资料的语言偏好（TMDB 的 `language`）。
///
/// 存储仍然是唯一真相，查询端照旧直接读 [currentTVInfoLanguage]；这个 provider
/// 只是让设置页能被「别处改了这个值」通知到 —— 通用页切界面语言时会顺手改写
/// 偏好（见 `view/setting/general.dart`），影视资料页得跟着显示新值，别还写着
/// 旧的那个。
@riverpod
class TvInfoLanguage extends _$TvInfoLanguage {
  @override
  String build() => currentTVInfoLanguage();

  void update(String value) {
    if (state == value) return;
    state = value;
    // 落盘时自己会 trim；这里保留原样，免得输入到一半的空格被改掉、光标乱跳。
    unawaited(saveTVInfoLanguage(value));
  }
}
