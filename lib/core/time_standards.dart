import 'formatting.dart';

/// A canonical, fixed-offset time standard shown on the world-time board.
///
/// An offset can have more than one legal standard (for example UTC+8 is used
/// by China, Western Australia and several other places). The board lists one
/// widely-used reference for every UTC offset from UTC−12 to UTC+14, while the
/// city list continues to use the full IANA database and its DST rules.
class TimeStandard {
  const TimeStandard({
    required this.offsetMinutes,
    required this.abbreviation,
    required this.nameZh,
    required this.nameEn,
    required this.regions,
  });

  final int offsetMinutes;
  final String abbreviation;
  final String nameZh;
  final String nameEn;
  final List<String> regions;

  Duration get offset => Duration(minutes: offsetMinutes);

  String get offsetLabel => formatUtcOffset(offset);

  /// For example: "CST · UTC+8 中国标准时间".
  String get label => '$abbreviation · $offsetLabel $nameZh';

  /// List/overlay headline without the abbreviation prefix.
  ///
  /// For example: "UTC+8 中国标准时间".
  String get title => '$offsetLabel $nameZh';

  String get regionLine => regions.join(' · ');

  bool matches(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final String normalizedQuery = normalizeOffsetSearch(q);
    final String haystack = <String>[
      abbreviation,
      nameZh,
      nameEn,
      offsetLabel,
      regionLine,
    ].join(' ').toLowerCase();
    if (haystack.contains(q) || abbreviation.toLowerCase() == q) return true;

    // Only normalize word boundaries for offset-like queries. Otherwise a
    // short abbreviation such as "cst" would also match "pacific standard
    // time" once spaces are stripped.
    final String compactQuery = normalizedQuery.replaceAll(' ', '');
    final bool isOffsetQuery = RegExp(r'^(?:utc|gmt)?[+-]?\d')
        .hasMatch(compactQuery);
    return isOffsetQuery &&
        normalizeOffsetSearch(haystack).contains(compactQuery);
  }
}

/// Makes "utc-5", "UTC−5" and "UTC − 5" comparable.
String normalizeOffsetSearch(String input) => input
    .toLowerCase()
    .replaceAll('−', '-')
    .replaceAll('–', '-')
    .replaceAll(' ', '');

/// All standard offsets on whole-quarter-hour boundaries from UTC−12 to UTC+14.
const List<TimeStandard> kTimeStandards = <TimeStandard>[
  TimeStandard(
    offsetMinutes: -720,
    abbreviation: 'AoE',
    nameZh: '国际日期变更线西部时间',
    nameEn: 'Anywhere on Earth',
    regions: <String>['国际日期变更线西部', '豪兰岛', '贝克岛'],
  ),
  TimeStandard(
    offsetMinutes: -660,
    abbreviation: 'SST',
    nameZh: '萨摩亚标准时间',
    nameEn: 'Samoa Standard Time',
    regions: <String>['美属萨摩亚', '萨摩亚'],
  ),
  TimeStandard(
    offsetMinutes: -600,
    abbreviation: 'HST',
    nameZh: '夏威夷标准时间',
    nameEn: 'Hawaii Standard Time',
    regions: <String>['夏威夷', '法属波利尼西亚部分岛屿'],
  ),
  TimeStandard(
    offsetMinutes: -570,
    abbreviation: 'MART',
    nameZh: '马克萨斯群岛时间',
    nameEn: 'Marquesas Islands Time',
    regions: <String>['法属波利尼西亚', '马克萨斯群岛'],
  ),
  TimeStandard(
    offsetMinutes: -540,
    abbreviation: 'AKST',
    nameZh: '阿拉斯加标准时间',
    nameEn: 'Alaska Standard Time',
    regions: <String>['美国阿拉斯加', '阿拉斯加阿留申群岛'],
  ),
  TimeStandard(
    offsetMinutes: -480,
    abbreviation: 'PST',
    nameZh: '太平洋标准时间',
    nameEn: 'Pacific Standard Time',
    regions: <String>['美国太平洋沿岸', '加拿大不列颠哥伦比亚'],
  ),
  TimeStandard(
    offsetMinutes: -420,
    abbreviation: 'MST',
    nameZh: '北美山地标准时间',
    nameEn: 'Mountain Standard Time',
    regions: <String>['美国山地各州', '加拿大艾伯塔', '墨西哥西北部'],
  ),
  TimeStandard(
    offsetMinutes: -360,
    abbreviation: 'CST',
    nameZh: '北美中部标准时间',
    nameEn: 'Central Standard Time',
    regions: <String>['美国中部各州', '加拿大中部', '墨西哥中部'],
  ),
  TimeStandard(
    offsetMinutes: -300,
    abbreviation: 'EST',
    nameZh: '北美东部标准时间',
    nameEn: 'Eastern Standard Time',
    regions: <String>['美国东部各州', '加拿大安大略', '秘鲁'],
  ),
  TimeStandard(
    offsetMinutes: -240,
    abbreviation: 'AST',
    nameZh: '大西洋标准时间',
    nameEn: 'Atlantic Standard Time',
    regions: <String>['加拿大海洋省份', '百慕大', '加勒比海部分地区'],
  ),
  TimeStandard(
    offsetMinutes: -210,
    abbreviation: 'NST',
    nameZh: '纽芬兰标准时间',
    nameEn: 'Newfoundland Standard Time',
    regions: <String>['加拿大纽芬兰', '拉布拉多东南部'],
  ),
  TimeStandard(
    offsetMinutes: -180,
    abbreviation: 'ART',
    nameZh: '阿根廷标准时间',
    nameEn: 'Argentina Time',
    regions: <String>['阿根廷', '乌拉圭', '巴西部分地区'],
  ),
  TimeStandard(
    offsetMinutes: -120,
    abbreviation: 'FNT',
    nameZh: '费尔南多-迪诺罗尼亚时间',
    nameEn: 'Fernando de Noronha Time',
    regions: <String>['巴西费尔南多-迪诺罗尼亚群岛'],
  ),
  TimeStandard(
    offsetMinutes: -60,
    abbreviation: 'CVT',
    nameZh: '佛得角标准时间',
    nameEn: 'Cape Verde Time',
    regions: <String>['佛得角', '葡萄牙亚速尔群岛部分岛屿'],
  ),
  TimeStandard(
    offsetMinutes: 0,
    abbreviation: 'UTC',
    nameZh: '协调世界时',
    nameEn: 'Coordinated Universal Time',
    regions: <String>['全球时间基准', '冰岛', '加纳', '葡萄牙冬季时间'],
  ),
  TimeStandard(
    offsetMinutes: 60,
    abbreviation: 'CET',
    nameZh: '中欧标准时间',
    nameEn: 'Central European Time',
    regions: <String>['德国', '法国', '意大利', '西班牙', '荷兰'],
  ),
  TimeStandard(
    offsetMinutes: 120,
    abbreviation: 'EET',
    nameZh: '东欧标准时间',
    nameEn: 'Eastern European Time',
    regions: <String>['芬兰', '希腊', '罗马尼亚', '保加利亚'],
  ),
  TimeStandard(
    offsetMinutes: 180,
    abbreviation: 'MSK',
    nameZh: '莫斯科标准时间',
    nameEn: 'Moscow Standard Time',
    regions: <String>['俄罗斯莫斯科', '土耳其', '沙特阿拉伯', '肯尼亚'],
  ),
  TimeStandard(
    offsetMinutes: 210,
    abbreviation: 'IRST',
    nameZh: '伊朗标准时间',
    nameEn: 'Iran Standard Time',
    regions: <String>['伊朗'],
  ),
  TimeStandard(
    offsetMinutes: 240,
    abbreviation: 'GST',
    nameZh: '海湾标准时间',
    nameEn: 'Gulf Standard Time',
    regions: <String>['阿联酋', '阿曼', '格鲁吉亚', '亚美尼亚'],
  ),
  TimeStandard(
    offsetMinutes: 270,
    abbreviation: 'AFT',
    nameZh: '阿富汗时间',
    nameEn: 'Afghanistan Time',
    regions: <String>['阿富汗'],
  ),
  TimeStandard(
    offsetMinutes: 300,
    abbreviation: 'PKT',
    nameZh: '巴基斯坦标准时间',
    nameEn: 'Pakistan Standard Time',
    regions: <String>['巴基斯坦', '乌兹别克斯坦', '塔吉克斯坦'],
  ),
  TimeStandard(
    offsetMinutes: 330,
    abbreviation: 'IST',
    nameZh: '印度标准时间',
    nameEn: 'India Standard Time',
    regions: <String>['印度', '斯里兰卡'],
  ),
  TimeStandard(
    offsetMinutes: 345,
    abbreviation: 'NPT',
    nameZh: '尼泊尔时间',
    nameEn: 'Nepal Time',
    regions: <String>['尼泊尔'],
  ),
  TimeStandard(
    offsetMinutes: 360,
    abbreviation: 'BDT',
    nameZh: '孟加拉国标准时间',
    nameEn: 'Bangladesh Standard Time',
    regions: <String>['孟加拉国', '不丹', '吉尔吉斯斯坦'],
  ),
  TimeStandard(
    offsetMinutes: 390,
    abbreviation: 'MMT',
    nameZh: '缅甸时间',
    nameEn: 'Myanmar Time',
    regions: <String>['缅甸', '科科斯群岛'],
  ),
  TimeStandard(
    offsetMinutes: 420,
    abbreviation: 'ICT',
    nameZh: '印度支那时间',
    nameEn: 'Indochina Time',
    regions: <String>['泰国', '越南', '柬埔寨', '老挝', '印度尼西亚西部'],
  ),
  TimeStandard(
    offsetMinutes: 480,
    abbreviation: 'CST',
    nameZh: '中国标准时间',
    nameEn: 'China Standard Time',
    regions: <String>['中国', '香港', '澳门', '台湾', '新加坡', '马来西亚', '菲律宾'],
  ),
  TimeStandard(
    offsetMinutes: 525,
    abbreviation: 'ACWST',
    nameZh: '澳大利亚中西部标准时间',
    nameEn: 'Australian Central Western Standard Time',
    regions: <String>['澳大利亚尤克拉', '澳大利亚西澳州东南部'],
  ),
  TimeStandard(
    offsetMinutes: 540,
    abbreviation: 'JST',
    nameZh: '日本标准时间',
    nameEn: 'Japan Standard Time',
    regions: <String>['日本', '韩国', '朝鲜', '印度尼西亚东部'],
  ),
  TimeStandard(
    offsetMinutes: 570,
    abbreviation: 'ACST',
    nameZh: '澳大利亚中部标准时间',
    nameEn: 'Australian Central Standard Time',
    regions: <String>['澳大利亚阿德莱德', '澳大利亚北领地', '澳大利亚南澳州'],
  ),
  TimeStandard(
    offsetMinutes: 600,
    abbreviation: 'AEST',
    nameZh: '澳大利亚东部标准时间',
    nameEn: 'Australian Eastern Standard Time',
    regions: <String>['澳大利亚悉尼', '墨尔本', '布里斯班', '巴布亚新几内亚'],
  ),
  TimeStandard(
    offsetMinutes: 630,
    abbreviation: 'LHST',
    nameZh: '豪勋爵岛标准时间',
    nameEn: 'Lord Howe Standard Time',
    regions: <String>['澳大利亚豪勋爵岛'],
  ),
  TimeStandard(
    offsetMinutes: 660,
    abbreviation: 'SBT',
    nameZh: '所罗门群岛时间',
    nameEn: 'Solomon Islands Time',
    regions: <String>['所罗门群岛', '瓦努阿图', '澳大利亚诺福克岛'],
  ),
  TimeStandard(
    offsetMinutes: 720,
    abbreviation: 'NZST',
    nameZh: '新西兰标准时间',
    nameEn: 'New Zealand Standard Time',
    regions: <String>['新西兰', '斐济', '图瓦卢', '南极麦克默多站'],
  ),
  TimeStandard(
    offsetMinutes: 765,
    abbreviation: 'CHAST',
    nameZh: '查塔姆群岛标准时间',
    nameEn: 'Chatham Islands Standard Time',
    regions: <String>['新西兰查塔姆群岛'],
  ),
  TimeStandard(
    offsetMinutes: 780,
    abbreviation: 'TOT',
    nameZh: '汤加时间',
    nameEn: 'Tonga Time',
    regions: <String>['汤加', '托克劳', '萨摩亚（夏令时）', '南极罗斯岛部分科考站'],
  ),
  TimeStandard(
    offsetMinutes: 840,
    abbreviation: 'LINT',
    nameZh: '莱恩群岛时间',
    nameEn: 'Line Islands Time',
    regions: <String>['基里巴斯莱恩群岛', '托克劳', '萨摩亚（夏令时）'],
  ),
];

/// Returns the reference standard for [offsetMinutes], or null when the offset
/// is not on a standard quarter-hour boundary.
TimeStandard? standardForOffsetMinutes(int offsetMinutes) {
  for (final TimeStandard standard in kTimeStandards) {
    if (standard.offsetMinutes == offsetMinutes) return standard;
  }
  return null;
}
