import 'package:material_ui/material_ui.dart';

import '../core/app_controller.dart';
import '../core/cities.dart';
import '../core/city_display.dart';
import '../core/formatting.dart';
import '../core/models.dart';
import '../core/time_standards.dart';
import 'day_rail.dart';
import 'detail_overlay.dart';
import 'style.dart';
import 'widgets.dart';

enum _WorldFilter { selected, all, standard, work }

/// The "世界时区" tab: a searchable, starrable standard-time board.
class WorldPage extends StatefulWidget {
  const WorldPage({super.key, required this.controller, required this.wide});

  final AppController controller;
  final bool wide;

  @override
  State<WorldPage> createState() => _WorldPageState();
}

class _WorldPageState extends State<WorldPage> {
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  _WorldFilter _filter = _WorldFilter.selected;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  bool _matchesQuery(City city) {
    final String q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (city.nameZh.toLowerCase().contains(q) ||
        city.nameEn.toLowerCase().contains(q) ||
        city.countryZh.toLowerCase().contains(q) ||
        city.tzId.toLowerCase().contains(q)) {
      return true;
    }
    // "UTC+8", "utc-5" etc. match the city's current standard offset.
    final String offset = formatUtcOffset(
      widget.controller.cityUtcOffset(city),
    );
    return offset.toLowerCase().contains(q) ||
        normalizeOffsetSearch(offset).contains(normalizeOffsetSearch(q));
  }

  List<City> _visibleCities() {
    final List<City> base;
    switch (_filter) {
      case _WorldFilter.selected:
        base = widget.controller.selectedCities;
      case _WorldFilter.all:
        base = kCitiesSorted;
      case _WorldFilter.standard:
        return const <City>[];
      case _WorldFilter.work:
        base = kCitiesSorted
            .where((City city) {
              final CityReading reading = readCity(widget.controller, city);
              return reading.workLabel == '工作时段';
            })
            .toList(growable: false);
    }
    if (_query.trim().isEmpty) return base;
    return base.where(_matchesQuery).toList(growable: false);
  }

  List<TimeStandard> _visibleStandards() {
    if (_filter != _WorldFilter.standard) return const <TimeStandard>[];
    return kTimeStandards
        .where((TimeStandard standard) => standard.matches(_query))
        .toList(growable: false);
  }

  void _beginAdd() {
    setState(() {
      _filter = _WorldFilter.all;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _clearSearch() {
    _search.clear();
    setState(() {
      _query = '';
    });
  }

  void _setQuery(String value) {
    setState(() {
      _query = value;
    });
  }

  void _setFilter(_WorldFilter value) {
    if (_filter == value) return;
    setState(() {
      _filter = value;
    });
    _searchFocus.unfocus();
  }

  void _toggleCity(String id) {
    widget.controller.toggleCity(id);
    if (mounted) setState(() {});
  }

  void _openCityDetail(City city) {
    _searchFocus.unfocus();
    showCityDetail(context, widget.controller, city);
  }

  void _openStandardDetail(TimeStandard standard) {
    _searchFocus.unfocus();
    showStandardDetail(context, widget.controller, standard);
  }

  String _subtitle({required bool wide}) {
    if (_filter == _WorldFilter.standard) {
      return wide ? 'UTC−12 至 UTC+14 · 38 个固定偏移标准' : '38 个固定偏移标准';
    }
    final String base = '${widget.controller.selectedCities.length} 个已选';
    return wide ? '$base · 24 小时昼夜条' : base;
  }

  String get _searchHint =>
      _filter == _WorldFilter.standard ? '搜索标准时间，如 CST、UTC+8' : '搜索城市或时区';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (BuildContext context, Widget? child) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool desktopLayout =
                widget.wide && constraints.maxWidth >= OT.compactBreakpoint;
            final List<City> cities = _visibleCities();
            final List<TimeStandard> standards = _visibleStandards();
            if (desktopLayout) return _buildWide(cities, standards);
            return _buildCompact(cities, standards);
          },
        );
      },
    );
  }

  Widget _buildCompact(List<City> cities, List<TimeStandard> standards) {
    final AppController controller = widget.controller;
    final double bottomClearance = OT.navClearance(context, wide: false);
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '世界时区',
                          style: OT.text(
                            size: 28,
                            weight: FontWeight.w600,
                            height: 1.12,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _subtitle(wide: false),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: OT.text(
                            size: 12,
                            color: context.ot.muted,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  OTRoundIconButton(
                    key: const ValueKey<String>('world-add'),
                    icon: Icons.add_rounded,
                    tooltip: '添加城市',
                    onTap: _beginAdd,
                    filled: true,
                    size: 40,
                    iconSize: 22,
                  ),
                ],
              ),
              const SizedBox(height: 13),
              _WorldSearchField(
                controller: _search,
                focusNode: _searchFocus,
                query: _query,
                onChanged: _setQuery,
                onClear: _clearSearch,
                hintText: _searchHint,
              ),
              const SizedBox(height: 10),
              _WorldFilterChips(
                filter: _filter,
                selectedCount: controller.selectedCities.length,
                onChanged: _setFilter,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _buildCompactResults(cities, standards, bottomClearance),
        ),
      ],
    );
  }

  Widget _buildCompactResults(
    List<City> cities,
    List<TimeStandard> standards,
    double bottomClearance,
  ) {
    final AppController controller = widget.controller;
    if (_filter == _WorldFilter.standard) {
      if (standards.isEmpty) {
        return _emptyResults(bottomClearance: bottomClearance);
      }
      return ListView.separated(
        padding: EdgeInsets.fromLTRB(16, 0, 16, bottomClearance),
        itemCount: standards.length,
        itemBuilder: (BuildContext context, int index) {
          final TimeStandard standard = standards[index];
          return _WorldStandardCard(
            key: ValueKey<String>('standard-card-${standard.offsetMinutes}'),
            controller: controller,
            standard: standard,
            dense: true,
            onExpand: () => _openStandardDetail(standard),
          );
        },
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(height: 10),
      );
    }
    if (cities.isEmpty) return _emptyResults(bottomClearance: bottomClearance);
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomClearance),
      itemCount: cities.length,
      itemBuilder: (BuildContext context, int index) {
        final City city = cities[index];
        return _WorldCityCard(
          key: ValueKey<String>('world-card-${city.id}'),
          controller: controller,
          city: city,
          onToggle: () => _toggleCity(city.id),
          onExpand: () => _openCityDetail(city),
          dense: true,
        );
      },
      separatorBuilder: (BuildContext context, int index) =>
          const SizedBox(height: 10),
    );
  }

  Widget _emptyResults({required double bottomClearance}) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomClearance),
      child: _WorldEmpty(
        filter: _filter,
        hasQuery: _query.trim().isNotEmpty,
        onClearSearch: _clearSearch,
        onShowAll: () => _setFilter(_WorldFilter.all),
        onShowSelected: () => _setFilter(_WorldFilter.selected),
      ),
    );
  }

  Widget _buildWide(List<City> cities, List<TimeStandard> standards) {
    final AppController controller = widget.controller;
    final double bottomClearance = OT.navClearance(context, wide: true);
    return Padding(
      padding: const EdgeInsets.fromLTRB(36, 24, 36, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: OT.contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '世界时区',
                          style: OT.text(
                            size: 32,
                            weight: FontWeight.w600,
                            height: 1.1,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _subtitle(wide: true),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: OT.text(
                            size: 13,
                            color: context.ot.muted,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  SizedBox(
                    width: 340,
                    child: _WorldSearchField(
                      controller: _search,
                      focusNode: _searchFocus,
                      query: _query,
                      onChanged: _setQuery,
                      onClear: _clearSearch,
                      hintText: _searchHint,
                    ),
                  ),
                  const SizedBox(width: 12),
                  OTRoundIconButton(
                    key: const ValueKey<String>('world-add'),
                    icon: Icons.add_rounded,
                    tooltip: '添加城市',
                    onTap: _beginAdd,
                    filled: true,
                    size: 44,
                    iconSize: 24,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _WorldFilterChips(
                filter: _filter,
                selectedCount: controller.selectedCities.length,
                onChanged: _setFilter,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _buildWideResults(cities, standards, bottomClearance),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWideResults(
    List<City> cities,
    List<TimeStandard> standards,
    double bottomClearance,
  ) {
    final bool standardMode = _filter == _WorldFilter.standard;
    if (standardMode ? standards.isEmpty : cities.isEmpty) {
      return _emptyResults(bottomClearance: bottomClearance);
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const double gap = 14;
        final double cardWidth = (constraints.maxWidth - gap) / 2;
        final List<Widget> cards = standardMode
            ? <Widget>[
                for (final TimeStandard standard in standards)
                  _WorldStandardCard(
                    key: ValueKey<String>(
                      'standard-card-${standard.offsetMinutes}',
                    ),
                    controller: widget.controller,
                    standard: standard,
                    dense: false,
                    onExpand: () => _openStandardDetail(standard),
                  ),
              ]
            : <Widget>[
                for (final City city in cities)
                  _WorldCityCard(
                    key: ValueKey<String>('world-card-${city.id}'),
                    controller: widget.controller,
                    city: city,
                    onToggle: () => _toggleCity(city.id),
                    onExpand: () => _openCityDetail(city),
                    dense: false,
                  ),
              ];
        return SingleChildScrollView(
          padding: EdgeInsets.only(bottom: bottomClearance),
          child: Wrap(
            spacing: gap,
            runSpacing: gap,
            children: <Widget>[
              for (final Widget card in cards)
                SizedBox(width: cardWidth, child: card),
            ],
          ),
        );
      },
    );
  }
}

class _WorldSearchField extends StatelessWidget {
  const _WorldSearchField({
    required this.controller,
    required this.focusNode,
    required this.query,
    required this.onChanged,
    required this.onClear,
    required this.hintText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.only(left: 14, right: 6),
      decoration: BoxDecoration(
        color: context.ot.paper,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: context.ot.line),
      ),
      alignment: Alignment.centerLeft,
      child: Row(
        children: <Widget>[
          Icon(Icons.search_rounded, size: 20, color: context.ot.muted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: const ValueKey<String>('world-search'),
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: OT.text(size: 13.5, weight: FontWeight.w500, height: 1.2),
              cursorColor: context.ot.ink,
              cursorWidth: 1.4,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                hintText: hintText,
                hintStyle: OT.text(
                  size: 13.5,
                  weight: FontWeight.w400,
                  color: context.ot.faint,
                  height: 1.2,
                ),
              ),
            ),
          ),
          if (query.isNotEmpty)
            Semantics(
              button: true,
              label: '清除搜索',
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onClear,
                  child: Padding(
                    padding: EdgeInsets.all(7),
                    child: Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: context.ot.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WorldFilterChips extends StatelessWidget {
  const _WorldFilterChips({
    required this.filter,
    required this.selectedCount,
    required this.onChanged,
  });

  final _WorldFilter filter;
  final int selectedCount;
  final ValueChanged<_WorldFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        _WorldFilterChip(
          key: const ValueKey<String>('filter-selected'),
          label: '已选 $selectedCount',
          selected: filter == _WorldFilter.selected,
          onTap: () => onChanged(_WorldFilter.selected),
        ),
        _WorldFilterChip(
          key: const ValueKey<String>('filter-all'),
          label: '全部时区',
          selected: filter == _WorldFilter.all,
          onTap: () => onChanged(_WorldFilter.all),
        ),
        _WorldFilterChip(
          key: const ValueKey<String>('filter-standard'),
          label: '标准时间',
          selected: filter == _WorldFilter.standard,
          onTap: () => onChanged(_WorldFilter.standard),
        ),
        _WorldFilterChip(
          key: const ValueKey<String>('filter-work'),
          label: '工作时段',
          selected: filter == _WorldFilter.work,
          onTap: () => onChanged(_WorldFilter.work),
        ),
      ],
    );
  }
}

class _WorldFilterChip extends StatelessWidget {
  const _WorldFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? context.ot.ink : context.ot.paper,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: selected ? context.ot.ink : context.ot.line,
              ),
            ),
            child: Text(
              label,
              style: OT.text(
                size: 12,
                weight: FontWeight.w500,
                color: selected ? context.ot.onInverse : context.ot.ink,
                height: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorldCityCard extends StatelessWidget {
  const _WorldCityCard({
    super.key,
    required this.controller,
    required this.city,
    required this.onToggle,
    required this.dense,
    required this.onExpand,
  });

  final AppController controller;
  final City city;
  final VoidCallback onToggle;
  final bool dense;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final CityReading reading = readCity(controller, city);
    final bool selected = controller.isCitySelected(city.id);
    final Color dayTone = reading.isDaylight
        ? context.ot.warning
        : context.ot.info;
    final double iconSize = dense ? 34 : 38;
    final double px = dense ? 14 : 16;
    final double pt = dense ? 11 : 12;

    final Widget card = OTPlate(
      padding: EdgeInsets.fromLTRB(px, pt, dense ? 10 : 14, pt),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: dense
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: iconSize,
                height: iconSize,
                decoration: BoxDecoration(
                  color: dayTone.withValues(alpha: 0.13),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  reading.isDaylight
                      ? Icons.wb_sunny_outlined
                      : Icons.dark_mode_outlined,
                  size: dense ? 16 : 18,
                  color: dayTone,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      city.nameZh,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OT.text(
                        size: dense ? 16 : 17,
                        weight: FontWeight.w600,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      reading.worldSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OT.text(
                        size: dense ? 11.2 : 12,
                        color: context.ot.muted,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (reading.relativeDay != null)
                    Text(
                      reading.relativeDay!,
                      style: OT.text(
                        size: 9.5,
                        weight: FontWeight.w600,
                        color: context.ot.muted,
                        height: 1.1,
                      ),
                    ),
                  Text(
                    formatHhmm(reading.time),
                    style: OT.text(
                      size: dense ? 24 : 25,
                      weight: FontWeight.w500,
                      height: 1.05,
                      letterSpacing: -0.4,
                      numeric: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 2),
              Semantics(
                button: true,
                selected: selected,
                label: selected ? '取消星标 ${city.nameZh}' : '星标 ${city.nameZh}',
                child: Tooltip(
                  message: selected ? '从首页移除' : '添加到首页',
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      key: ValueKey<String>('star-${city.id}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onToggle,
                      child: SizedBox(
                        width: 30,
                        height: 30,
                        child: Icon(
                          selected
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 22,
                          color: selected ? context.ot.ink : context.ot.faint,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: dense ? 7 : 6),
          Row(
            children: <Widget>[
              _InfoPill(
                icon: reading.isDaylight
                    ? Icons.wb_sunny_outlined
                    : Icons.dark_mode_outlined,
                label: reading.daylightLabel,
                filled: false,
              ),
              const SizedBox(width: 6),
              _InfoPill(
                icon: Icons.work_outline,
                label: reading.workLabel,
                filled: reading.workLabel == '工作时段',
              ),
              const Spacer(),
              Text(
                reading.differenceText,
                maxLines: 1,
                style: OT.text(
                  size: dense ? 11.2 : 12,
                  weight: FontWeight.w500,
                  color: context.ot.muted,
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                Icons.open_in_full_rounded,
                size: dense ? 13 : 15,
                color: context.ot.muted,
              ),
            ],
          ),
          SizedBox(height: dense ? 3 : 5),
          DayRail(reading: reading),
        ],
      ),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onExpand,
        child: card,
      ),
    );
  }
}

class _WorldStandardCard extends StatelessWidget {
  const _WorldStandardCard({
    super.key,
    required this.controller,
    required this.standard,
    required this.dense,
    required this.onExpand,
  });

  final AppController controller;
  final TimeStandard standard;
  final bool dense;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final Duration localOffset = controller.localUtcOffset;
    final int deltaMinutes = standard.offsetMinutes - localOffset.inMinutes;
    final DateTime zoneTime = controller.nowUtc.add(standard.offset);
    final String? relativeDay = relativeDayLabel(zoneTime, controller.nowLocal);
    final String difference = clockDifference(Duration(minutes: deltaMinutes));
    final Widget card = OTPlate(
      padding: EdgeInsets.fromLTRB(
        dense ? 14 : 16,
        dense ? 11 : 12,
        dense ? 10 : 14,
        dense ? 11 : 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: dense ? 46 : 50,
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: ot.chip,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    standard.abbreviation,
                    style: OT.text(
                      size: 12,
                      weight: FontWeight.w600,
                      height: 1,
                      numeric: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  standard.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: OT.text(
                    size: dense ? 13.2 : 14.4,
                    weight: FontWeight.w600,
                    height: 1.32,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (relativeDay != null)
                    Text(
                      relativeDay,
                      style: OT.text(
                        size: 9.5,
                        weight: FontWeight.w600,
                        color: ot.muted,
                        height: 1.1,
                      ),
                    ),
                  Text(
                    formatHhmm(zoneTime),
                    style: OT.text(
                      size: dense ? 24 : 25,
                      weight: FontWeight.w500,
                      height: 1.05,
                      letterSpacing: -0.4,
                      numeric: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.open_in_full_rounded,
                size: dense ? 13 : 15,
                color: ot.muted,
              ),
            ],
          ),
          SizedBox(height: dense ? 6 : 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '固定偏移 · 不实行夏令时',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OT.text(size: 11.2, color: ot.muted, height: 1.2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                difference,
                maxLines: 1,
                style: OT.text(
                  size: dense ? 11.2 : 12,
                  weight: FontWeight.w500,
                  color: ot.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onExpand,
        child: card,
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    required this.filled,
  });

  final IconData icon;
  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final Color fg = filled ? context.ot.onInverse : context.ot.muted;
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: filled ? context.ot.ink : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        border: filled ? null : Border.all(color: context.ot.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 11.5, color: fg),
          const SizedBox(width: 3),
          Text(
            label,
            style: OT.text(
              size: 10.5,
              weight: FontWeight.w500,
              color: fg,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorldEmpty extends StatelessWidget {
  const _WorldEmpty({
    required this.filter,
    required this.hasQuery,
    required this.onClearSearch,
    required this.onShowAll,
    required this.onShowSelected,
  });

  final _WorldFilter filter;
  final bool hasQuery;
  final VoidCallback onClearSearch;
  final VoidCallback onShowAll;
  final VoidCallback onShowSelected;

  @override
  Widget build(BuildContext context) {
    final bool selectedEmpty = filter == _WorldFilter.selected;
    final String title;
    final String subtitle;
    final String actionLabel;
    final VoidCallback action;
    if (hasQuery) {
      if (filter == _WorldFilter.standard) {
        title = '没有找到匹配的标准时间';
        subtitle = '试试“UTC+8”“CST”或“中国标准时间”，或清除搜索查看全部标准。';
      } else {
        title = '没有找到匹配的城市';
        subtitle = '换一个中文名、英文名或时区试试，例如“东京”“London”或“UTC+8”。';
      }
      actionLabel = '清除搜索';
      action = onClearSearch;
    } else if (selectedEmpty) {
      title = '还没有星标城市';
      subtitle = '点右上角 + 浏览全部时区，把常用城市加入首页。';
      actionLabel = '浏览全部时区';
      action = onShowAll;
    } else if (filter == _WorldFilter.work) {
      title = '现在没有城市处于工作时段';
      subtitle = '换个筛选，看看其他时区现在几点。';
      actionLabel = '查看全部时区';
      action = onShowAll;
    } else {
      title = '没有找到城市';
      subtitle = '稍后重试，或查看已选城市。';
      actionLabel = '查看已选';
      action = onShowSelected;
    }
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: OTPlate(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: context.ot.chip,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    hasQuery ? Icons.search_off_rounded : Icons.public_rounded,
                    size: 22,
                    color: context.ot.muted,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: OT.text(
                    size: 17,
                    weight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: OT.text(
                    size: 12.5,
                    color: context.ot.muted,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 16),
                OTPillButton(
                  label: actionLabel,
                  onPressed: action,
                  dense: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
