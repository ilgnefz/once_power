/// 把一批条目整块搬到列表的哪个位置。
///
/// 只描述「块放在哪」，块内部的相对顺序不动。
enum MovePosition { first, middle, last }

/// 「同类型 / 同路径 / 同组」里比的是哪个字段。
///
/// 批量选择与批量移除共用一套匹配规则：菜单上并排的三项各自对应一个值，
/// 免得两处各写一遍 if-else 之后口径跑偏。
enum SameField { type, folder, group }
