use icu_collator::preferences::CollationNumericOrdering;
use icu_collator::{options::CollatorOptions, Collator, CollatorPreferences};
use icu_locale::Locale;

/// 排序用的 locale。中文按拼音，其他语言走 root collation（各自成组，不混排）。
///
/// 不跟随界面语言：文件名是中文时，界面开成英文也该按拼音排；
/// 而 root 对拉丁、西里尔、希腊、阿拉伯等语言的顺序本来就是正确的。
const LOCALE: &str = "zh";

/// 给每个名字算一个排序键，Dart 侧直接按字节比较。
///
/// 不能把比较交给 Rust 一条一条做：两万个文件要比较几十万次，每次跨一遍 FFI
/// 会慢到不可用。排序键只有 20~40 字节，一次批量返回，之后完全是本地内存操作。
///
/// [CollationNumericOrdering::True] 让 `照片2` 排在 `照片10` 前 —— 文件名里的
/// 编号不这样处理基本没法看。
///
/// 返回空列表表示 colator 创建失败（数据缺失之类），调用方回退到普通比较。
#[flutter_rust_bridge::frb(sync)]
pub fn collation_keys(names: Vec<String>) -> Vec<Vec<u8>> {
    let mut prefs: CollatorPreferences = match LOCALE.parse::<Locale>() {
        Ok(locale) => locale.into(),
        Err(_) => return Vec::new(),
    };
    prefs.numeric_ordering = Some(CollationNumericOrdering::True);

    let Ok(collator) = Collator::try_new(prefs, CollatorOptions::default()) else {
        return Vec::new();
    };

    names
        .iter()
        .map(|name| {
            // 键分配失败也只会空键，排在最前面，不至于整个列表排不出来。
            let mut key: Vec<u8> = Vec::with_capacity(name.len() * 2);
            let _ = collator.write_sort_key_utf8_to(name.as_bytes(), &mut key);
            key
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::collation_keys;

    fn sorted(mut names: Vec<&str>) -> Vec<String> {
        let keys = collation_keys(names.iter().map(|s| s.to_string()).collect());
        assert_eq!(keys.len(), names.len());
        let mut indexed: Vec<(Vec<u8>, &str)> = keys.into_iter().zip(names.drain(..)).collect();
        indexed.sort_by(|a, b| a.0.cmp(&b.0));
        indexed.into_iter().map(|(_, n)| n.to_string()).collect()
    }

    #[test]
    fn numbers_are_compared_as_numbers() {
        assert_eq!(
            sorted(vec!["照片10", "照片2", "照片1"]),
            ["照片1", "照片2", "照片10"]
        );
        assert_eq!(
            sorted(vec!["file10", "file2", "file1"]),
            ["file1", "file2", "file10"]
        );
    }

    #[test]
    fn chinese_sorts_by_pinyin() {
        // 李(li) < 王(wang) < 张(zhang)
        assert_eq!(
            sorted(vec!["张三", "李四", "王五"]),
            ["李四", "王五", "张三"]
        );
    }

    #[test]
    fn scripts_do_not_mix() {
        // 汉字整体排在拉丁之前，组内各自有序。
        assert_eq!(
            sorted(vec!["banana", "苹果", "apple"]),
            ["苹果", "apple", "banana"]
        );
    }

    #[test]
    fn slavic_and_greek_follow_their_alphabets() {
        assert_eq!(
            sorted(vec!["яблоко", "арбуз", "ёж"]),
            ["арбуз", "ёж", "яблоко"]
        );
        assert_eq!(sorted(vec!["βήτα", "άλφα"]), ["άλφα", "βήτα"]);
    }

    #[test]
    fn empty_name_sorts_first() {
        assert_eq!(sorted(vec!["photo", ""]), ["", "photo"]);
    }
}
