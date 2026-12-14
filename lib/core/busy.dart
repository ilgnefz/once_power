/// 「会动磁盘文件」的批量操作互斥锁。
///
/// 重命名、整理、撤销、日志恢复都在搬同一批文件：重命名会先把文件改成
/// `.once-power.tmp` 再改成目标名，这时候另一条流程同时去搬它，拿到的就是
/// 临时名，日志里的路径也跟着对不上。以前各自守着自己的 `_running`，只挡
/// 得住自己连点两下，挡不住两条流程撞车。
///
/// 用全局标志而不是传 provider：这几个操作都是「一次只跑一个」的独占任务，
/// 没有并发需求，一个 bool 最直白。
library;

bool _busy = false;

/// 有没有批量操作正在跑（界面可以据此提示「请稍后」）。
bool get fileTaskRunning => _busy;

/// 抢占执行权，成功返回 true。抢不到就说明别的操作正在跑，调用方直接收手。
bool beginFileTask() {
  if (_busy) return false;
  _busy = true;
  return true;
}

/// 放开执行权。同一时刻只有一个持有者，所以不需要传是谁放的。
void endFileTask() => _busy = false;
