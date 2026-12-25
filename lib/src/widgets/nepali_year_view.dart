import 'package:flutter/material.dart';

import '../core/nepali_date_utils.dart';
import '../core/nepali_month_grid.dart';
import '../engine/language.dart';
import '../engine/nepali_date.dart';
import '../l10n/calendar_labels.dart';
import '../models/calendar_event.dart';
import '../theme/nepali_calendar_theme.dart';

/// All twelve months of a BS year on one page.
///
/// Fits as many months per row as the width allows. Put it in a scroll view.
class NepaliYearView extends StatelessWidget {
  /// Creates a year view.
  const NepaliYearView({
    super.key,
    required this.year,
    this.events,
    this.language = Language.english,
    this.theme,
    this.onMonthTap,
  });

  /// BS year to show.
  final int year;

  /// Events keyed by day. Holidays are tinted; other events are bold.
  final Map<NepaliDate, List<CalendarEvent>>? events;

  /// Language for names and digits.
  final Language language;

  /// Visual overrides.
  final NepaliCalendarTheme? theme;

  /// Called with the first day of a month when that month is tapped.
  final ValueChanged<NepaliDate>? onMonthTap;

  @override
  Widget build(BuildContext context) {
    final resolved = (theme ?? const NepaliCalendarTheme()).resolve(context);
    final marked = <String>{};
    final holidays = <String>{};
    events?.forEach((date, list) {
      if (date.year != year || list.isEmpty) return;
      final key = NepaliDateUtils.dayKey(date);
      marked.add(key);
      if (list.any((e) => e.isHoliday)) holidays.add(key);
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / 160).floor().clamp(1, 6);
        return Wrap(
          children: <Widget>[
            for (var month = 1; month <= 12; month++)
              SizedBox(
                width: constraints.maxWidth / columns,
                child: _MiniMonth(
                  grid: NepaliMonthGrid(year, month),
                  language: language,
                  theme: resolved,
                  marked: marked,
                  holidays: holidays,
                  onTap: onMonthTap == null
                      ? null
                      : () => onMonthTap!(NepaliDate(year, month)),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MiniMonth extends StatelessWidget {
  const _MiniMonth({
    required this.grid,
    required this.language,
    required this.theme,
    required this.marked,
    required this.holidays,
    required this.onTap,
  });

  final NepaliMonthGrid grid;
  final Language language;
  final NepaliCalendarTheme theme;
  final Set<String> marked;
  final Set<String> holidays;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              NepaliCalendarLabels.monthName(grid.month, language),
              style: theme.headerTextStyle?.copyWith(
                color: theme.headerForegroundColor,
              ),
            ),
            const SizedBox(height: 4),
            for (var week = 0; week < grid.rowCount; week++)
              Row(
                children: <Widget>[
                  for (final cell in grid.row(week))
                    Expanded(child: _day(cell)),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _day(NepaliGridDay cell) {
    const height = 20.0;
    if (!cell.inMonth) return const SizedBox(height: height);

    final key = NepaliDateUtils.dayKey(cell.date);
    final isToday =
        NepaliDateUtils.isSameDay(cell.date, NepaliDateUtils.today());
    final Color? color;
    if (isToday) {
      color = theme.selectedDayColor;
    } else if (holidays.contains(key)) {
      color = theme.holidayColor;
    } else if (NepaliDateUtils.isWeekend(cell.date)) {
      color = theme.weekendLabelColor;
    } else {
      color = theme.dayColor;
    }

    return Container(
      height: height,
      alignment: Alignment.center,
      decoration: isToday
          ? BoxDecoration(
              shape: BoxShape.circle,
              color: theme.selectedDayBackgroundColor,
            )
          : null,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          NepaliCalendarLabels.digits(cell.date.day, language),
          style: (theme.dayTextStyle ?? const TextStyle()).copyWith(
            fontSize: 11,
            color: color,
            fontWeight: isToday || marked.contains(key)
                ? FontWeight.w700
                : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
