import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:once_power/core/tv_info_cache.dart';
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
    this.items = const <TVInfo>[],
    this.selected = 0,
  });

  final bool loading;

  /// 查过没有：用来区分「还没点获取」和「查了但一条都没有」。
  final bool fetched;

  final String? error;
  final List<TVInfo> items;

  /// 选中的是第几条，默认 0 = 第一条（来源的相关度排序已经把最可能的放前面）。
  final int selected;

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
    final TVInfoLanguage language = currentTVInfoLanguage();
    final Map<String, List<TVInfo>> cached = <String, List<TVInfo>>{};

    for (final TVGroup group in targets) {
      final List<TVInfo>? hits = readTVInfoCache(group, language: language);
      if (hits != null) {
        cached[group.id] = hits;
        _write(group.id, TVInfoState(fetched: true, items: hits));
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
        _write(group.id, TVInfoState(fetched: true, items: result.items));
        if (result.items.isNotEmpty) {
          await _ensureDetail(group, result.items.first);
        }
      } else {
        _write(group.id, TVInfoState(fetched: true, error: result.error));
      }
    }
    // 资料变了，影视模式的新名字跟着变。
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

  /// 选中的候选没有详情缓存时才补一次请求；电影不发请求。
  Future<void> _ensureDetail(TVGroup group, TVInfo candidate) async {
    final TmdbMedia? media = group.kind.tmdbMedia;
    if (media == null) return;
    final TVInfoLanguage lang = currentTVInfoLanguage();
    if (readTVInfoDetail(
          candidate.id,
          group.kind,
          group.season,
          language: lang,
        ) !=
        null) {
      return;
    }
    final String flightKey = tvInfoDetailCacheKey(
      candidate.id,
      group.kind,
      group.season,
      language: lang,
    );
    if (_detailInFlight.contains(flightKey)) return;
    final String? key = tvInfoKey();
    if (media == TmdbMedia.tv && key == null) return;

    _detailInFlight.add(flightKey);
    try {
      final TVInfoDetailSearch result = await fetchTVInfoDetail(
        candidate,
        media: media,
        type: group.kind,
        season: group.season,
        key: key,
        language: lang,
      );
      if (result.isOk && result.detail != null) {
        await writeTVInfoDetail(result.detail!, language: lang);
        // 集名刚到，影视模式的新名字也要跟着刷新。
        if (ref.read(isTVModeProvider)) updateNameBy(ref.container);
      }
    } finally {
      _detailInFlight.remove(flightKey);
    }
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
