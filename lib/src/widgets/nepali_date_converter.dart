import 'package:flutter/material.dart';

import '../core/nepali_date_utils.dart';
import '../engine/language.dart';
import '../engine/nepali_date.dart';
import '../engine/nepali_date_names.dart';

/// A ready-made BS ⇄ AD converter: choose a direction, type a date, and see the
/// result with its weekday.
///
/// Accepts `yyyy-mm-dd` (also `/` or `.`) in ASCII or Devanagari digits.
class NepaliDateConverter extends StatefulWidget {
  /// Creates the converter.
  const NepaliDateConverter({
    super.key,
    this.initialDate,
    this.language = Language.english,
    this.onConverted,
  });

  /// Date shown first. Defaults to today.
  final NepaliDate? initialDate;

  /// Language for labels, digits and the weekday.
  final Language language;

  /// Fired with both dates whenever a valid date is entered.
  final void Function(NepaliDate bs, DateTime ad)? onConverted;

  @override
  State<NepaliDateConverter> createState() => _NepaliDateConverterState();
}

class _NepaliDateConverterState extends State<NepaliDateConverter> {
  late NepaliDate? _bs = widget.initialDate ?? NepaliDateUtils.today();
  bool _fromBs = true;
  late final TextEditingController _controller =
      TextEditingController(text: _isoBs(_bs!));

  bool get _np => widget.language == Language.nepali;

  static String _iso(int y, int m, int d) =>
      '$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';

  static String _isoBs(NepaliDate d) => _iso(d.year, d.month, d.day);

  static String _isoAd(NepaliDate d) {
    final ad = d.toDateTime();
    return _iso(ad.year, ad.month, ad.day);
  }

  /// Parses AD text to its BS date, or null when invalid or out of range.
  static NepaliDate? _parseAd(String text) {
    final ascii = text.trim().replaceAllMapped(
          RegExp('[०-९]'),
          (m) => '${m[0]!.codeUnitAt(0) - 0x0966}',
        );
    final match =
        RegExp(r'^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})$').firstMatch(ascii);
    if (match == null) return null;
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final ad = DateTime(int.parse(match[1]!), month, day);
    // DateTime rolls impossible dates over (31 Feb becomes 3 March).
    if (ad.month != month || ad.day != day) return null;
    final first = NepaliDate(kNckMinBsYear).toDateTime();
    final last = NepaliDate(
      kNckMaxBsYear,
      12,
      NepaliDateUtils.daysInMonth(kNckMaxBsYear, 12),
    ).toDateTime();
    if (ad.isBefore(first) || ad.isAfter(last)) return null;
    return NepaliDate.fromDateTime(ad);
  }

  void _handle(String text) {
    final bs = _fromBs ? NepaliDate.tryParse(text)?.dateOnly : _parseAd(text);
    setState(() => _bs = bs);
    if (bs != null) widget.onConverted?.call(bs, bs.toDateTime());
  }

  void _setDirection(bool fromBs) {
    setState(() {
      _fromBs = fromBs;
      final bs = _bs;
      _controller.text = bs == null ? '' : (fromBs ? _isoBs(bs) : _isoAd(bs));
    });
  }

  String _localized(String text) => _np
      ? text.replaceAllMapped(
          RegExp('[0-9]'),
          (m) => NepaliDateNames.digits(int.parse(m[0]!), widget.language),
        )
      : text;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bs = _bs;
    final bsLabel = _np ? 'वि.सं.' : 'BS';
    final adLabel = _np ? 'ई.सं.' : 'AD';
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SegmentedButton<bool>(
          segments: <ButtonSegment<bool>>[
            ButtonSegment<bool>(
              value: true,
              label: Text('$bsLabel → $adLabel'),
            ),
            ButtonSegment<bool>(
              value: false,
              label: Text('$adLabel → $bsLabel'),
            ),
          ],
          selected: <bool>{_fromBs},
          onSelectionChanged: (selection) => _setDirection(selection.first),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _controller,
          keyboardType: TextInputType.datetime,
          onChanged: _handle,
          decoration: InputDecoration(
            labelText: '${_fromBs ? bsLabel : adLabel} (yyyy-mm-dd)',
            border: const OutlineInputBorder(),
            errorText: bs == null && _controller.text.trim().isNotEmpty
                ? (_np ? 'मिति मिलेन' : 'Invalid or unsupported date')
                : null,
          ),
        ),
        if (bs != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            '${_localized(_fromBs ? _isoAd(bs) : _isoBs(bs))} '
            '${_fromBs ? adLabel : bsLabel}',
            style: textTheme.titleLarge,
          ),
          Text(
            NepaliDateNames.weekday(bs.weekday, widget.language),
            style: textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}
