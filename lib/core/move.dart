import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:once_power/core/sort.dart';
import 'package:once_power/core/update/update.dart';
import 'package:once_power/enmu/context_menu.dart';
import 'package:once_power/provider/file.dart';

/// 把 [ids] 里的一批条目整块挪到列表的开头 / 中间 / 末尾。
///
/// 排序状态下列表显示的是排序后的副本，只改底层顺序是看不见效果的：先把
/// 眼前的顺序固化成真实顺序、再切回默认顺序，之后的挪动才落在用户看到的排
/// 序上。不这么做还会出现「名称升序排着，却从中间插进去一条」的怪状。
void moveFilesTo(WidgetRef ref, List<String> ids, MovePosition position) {
  if (ids.isEmpty) return;
  freezeOrder(ref);
  ref.read(fileListProvider.notifier).moveTo(ids, position);
  // 顺序决定分类序号、前后缀序号，挪完必须重算一遍名字。
  requestUpdateName(ref);
}
