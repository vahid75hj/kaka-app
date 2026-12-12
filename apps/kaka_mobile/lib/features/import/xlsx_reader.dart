import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Minimal .xlsx reader: the first worksheet as rows of strings (shared and
/// inline strings, numbers as written). Dates stay Excel serial numbers;
/// `CsvImport.parseDate` understands those.
abstract final class XlsxReader {
  static List<List<String>> read(Uint8List bytes) {
    final all = readAll(bytes);
    if (all.isEmpty) throw const FormatException('no worksheet');
    return [
      for (final r in all.values.first)
        if (r.any((c) => c.trim().isNotEmpty)) r,
    ];
  }

  /// Every worksheet in tab order: name → rows. Rows keep their sheet position
  /// (blank rows become empty lists) so row numbers match what the user sees.
  /// Works with files saved by Excel, LibreOffice and Google Sheets.
  static Map<String, List<List<String>>> readAll(Uint8List bytes) {
    final zip = ZipDecoder().decodeBytes(bytes);
    String? text(String name) {
      final f = zip.findFile(name);
      return f == null ? null : utf8.decode(f.content as List<int>);
    }

    final shared = <String>[];
    final ss = text('xl/sharedStrings.xml');
    if (ss != null) {
      for (final si in XmlDocument.parse(ss).findAllElements('si')) {
        // Rich text runs (<r><t>) and phonetic hints (<rPh>) — keep only visible text.
        shared.add(
          si.findAllElements('t').where((t) => t.parentElement?.name.local != 'rPh').map((t) => t.innerText).join(),
        );
      }
    }
    final out = <String, List<List<String>>>{};
    for (final (name, path) in _sheets(zip, text)) {
      final xml = text(path);
      if (xml != null) out[name] = _rows(XmlDocument.parse(xml), shared);
    }
    return out;
  }

  static List<List<String>> _rows(XmlDocument sheet, List<String> shared) {
    final rows = <List<String>>[];
    for (final row in sheet.findAllElements('row')) {
      final at = (int.tryParse(row.getAttribute('r') ?? '') ?? rows.length + 1) - 1;
      while (rows.length < at) {
        rows.add(const []);
      }
      final cells = <int, String>{};
      var next = 0;
      for (final c in row.findElements('c')) {
        final ref = c.getAttribute('r');
        final col = ref == null ? next : _column(ref);
        next = col + 1;
        final type = c.getAttribute('t');
        final v = c.getElement('v')?.innerText ?? '';
        cells[col] = switch (type) {
          's' => (int.tryParse(v) ?? -1) >= 0 && int.parse(v) < shared.length ? shared[int.parse(v)] : '',
          'inlineStr' => c.findAllElements('t').map((t) => t.innerText).join(),
          'b' => v == '1' ? 'TRUE' : 'FALSE',
          _ => v,
        };
      }
      if (cells.isEmpty) {
        rows.add(const []);
        continue;
      }
      final width = cells.keys.reduce((a, b) => a > b ? a : b) + 1;
      rows.add([for (var i = 0; i < width; i++) cells[i] ?? '']);
    }
    return rows;
  }

  static List<(String, String)> _sheets(Archive zip, String? Function(String) text) {
    final wb = text('xl/workbook.xml');
    final rels = text('xl/_rels/workbook.xml.rels');
    if (wb != null && rels != null) {
      final targets = {
        for (final r in XmlDocument.parse(rels).findAllElements('Relationship'))
          r.getAttribute('Id'): r.getAttribute('Target') ?? '',
      };
      final out = <(String, String)>[];
      for (final sh in XmlDocument.parse(wb).findAllElements('sheet')) {
        final id = sh.attributes.where((a) => a.name.local == 'id').firstOrNull?.value;
        final t = targets[id];
        if (t == null) continue;
        out.add((sh.getAttribute('name') ?? 'Sheet${out.length + 1}', t.startsWith('/') ? t.substring(1) : 'xl/$t'));
      }
      if (out.isNotEmpty) return out;
    }
    final files = zip.files.map((f) => f.name).where((n) => n.startsWith('xl/worksheets/sheet')).toList()..sort();
    return [for (var i = 0; i < files.length; i++) ('Sheet${i + 1}', files[i])];
  }

  /// "AB12" → 27.
  static int _column(String ref) {
    var n = 0;
    for (final ch in ref.codeUnits) {
      if (ch < 65 || ch > 90) break;
      n = n * 26 + (ch - 64);
    }
    return n - 1;
  }
}
