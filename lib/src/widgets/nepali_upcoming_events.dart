import 'package:flutter/material.dart';

import '../core/nepali_date_utils.dart';
import '../engine/language.dart';
import '../engine/nepali_date.dart';
import '../engine/nepali_date_format.dart';
import '../engine/nepali_date_names.dart';
import '../models/calendar_event.dart';

/// The next few events in date order, each with the days remaining.
class NepaliUpcomingEvents extends StatelessWidget {
  /// Creates the list.
  const NepaliUpcomingEvents({
    super.key,
    required this.events,
    this.from,
    this.maxItems = 5,
    this.language = Language.english,
    this.onEventTap,
  });

  /// Events keyed by day. Past days are skipped.
  final Map<NepaliDate, List<CalendarEvent>> events;

  /// Day to count from. Defaults to today.
  final NepaliDate? from;

  /// Most events to show.
  final int maxItems;

  /// Language for dates and labels.
  final Language language;

  /// Tapped an event row.
  final void Function(NepaliDate date, CalendarEvent event)? onEventTap;

  String _remaining(int days) {
    final np = language == Language.nepali;
    if (days == 0) return np ? 'आज' : 'Today';
    if (days == 1) return np ? 'भोलि' : 'Tomorrow';
    final count = NepaliDateNames.digits(days, language);
    return np ? '$count दिन बाँकी' : '$count days left';
  }

  @override
  Widget build(BuildContext context) {
    final start = (from ?? NepaliDateUtils.today()).dateOnly;
    final days = events.keys.where((d) => !d.isBefore(start)).toList()
      ..sort((a, b) => a.compareTo(b));
    final upcoming = <(NepaliDate, CalendarEvent)>[
      for (final day in days)
        for (final event in events[day]!) (day, event),
    ].take(maxItems);

    if (upcoming.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          language == Language.nepali
              ? 'आगामी कार्यक्रम छैन'
              : 'No upcoming events',
          textAlign: TextAlign.center,
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final format = NepaliDateFormat('MMMM d, y', language);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final (day, event) in upcoming)
          ListTile(
            leading: Icon(
              event.isHoliday ? Icons.celebration : Icons.event,
              color: event.color ??
                  (event.isHoliday ? scheme.error : scheme.tertiary),
            ),
            title: Text(event.title),
            subtitle: Text(format.format(day)),
            trailing: Text(
              _remaining(day.dateOnly.difference(start).inDays),
            ),
            onTap: onEventTap == null ? null : () => onEventTap!(day, event),
          ),
      ],
    );
  }
}
