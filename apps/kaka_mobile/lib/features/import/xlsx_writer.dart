import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Minimal .xlsx writer: string cells only (inline), one worksheet per tab, bold header row,
/// right-to-left tabs optional. Opens in Excel, LibreOffice and Google Sheets.
abstract final class XlsxWriter {
  static Uint8List write(Map<String, List<List<String>>> sheets, {bool rtl = false}) {
    final names = sheets.keys.toList();
    final a = Archive();
    void add(String path, String content) {
      final bytes = utf8.encode(content);
      a.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    add(
      '[Content_Types].xml',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>${[for (var i = 0; i < names.length; i++) '<Override PartName="/xl/worksheets/sheet${i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'].join()}</Types>''',
    );
    add(
      '_rels/.rels',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>''',
    );
    add(
      'xl/workbook.xml',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>${[for (var i = 0; i < names.length; i++) '<sheet name="${_esc(names[i])}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'].join()}</sheets></workbook>''',
    );
    add(
      'xl/_rels/workbook.xml.rels',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">${[for (var i = 0; i < names.length; i++) '<Relationship Id="rId${i + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet${i + 1}.xml"/>'].join()}<Relationship Id="rId${names.length + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>''',
    );
    add(
      'xl/styles.xml',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><fonts count="3"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font><font><i/><sz val="10"/><color rgb="FF777777"/><name val="Calibri"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border/></borders><cellStyleXfs count="1"><xf/></cellStyleXfs><cellXfs count="3"><xf/><xf fontId="1" applyFont="1"/><xf fontId="2" applyFont="1"/></cellXfs></styleSheet>''',
    );
    for (var i = 0; i < names.length; i++) {
      final rows = sheets[names[i]]!;
      final b = StringBuffer(
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<sheetViews><sheetView workbookViewId="0"${rtl ? ' rightToLeft="1"' : ''}/></sheetViews>'
        '<cols><col min="1" max="12" width="22" customWidth="1"/></cols><sheetData>',
      );
      for (var r = 0; r < rows.length; r++) {
        // Bold header (first row of a data tab), grey italic hint rows.
        final hint = rows[r].isNotEmpty && rows[r].first.startsWith('#');
        final style = names[i] != 'README' && r == 0 ? 1 : (hint ? 2 : 0);
        b.write('<row r="${r + 1}">');
        for (var c = 0; c < rows[r].length; c++) {
          if (rows[r][c].isEmpty) continue;
          b.write(
            '<c r="${_col(c)}${r + 1}" t="inlineStr"${style == 0 ? '' : ' s="$style"'}><is><t xml:space="preserve">${_esc(rows[r][c])}</t></is></c>',
          );
        }
        b.write('</row>');
      }
      b.write('</sheetData></worksheet>');
      add('xl/worksheets/sheet${i + 1}.xml', b.toString());
    }
    return Uint8List.fromList(ZipEncoder().encode(a));
  }

  static String _col(int c) {
    var n = c + 1;
    var s = '';
    while (n > 0) {
      final m = (n - 1) % 26;
      s = String.fromCharCode(65 + m) + s;
      n = (n - 1) ~/ 26;
    }
    return s;
  }

  static String _esc(String s) =>
      s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
}
