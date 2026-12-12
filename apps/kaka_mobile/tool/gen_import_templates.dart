// Writes docs/import-templates/*.xlsx from ImportTemplates (the same files the app shares).
// Run from apps/kaka_mobile: dart run tool/gen_import_templates.dart
import 'dart:io';

import 'package:kaka_domain/kaka_domain.dart';
import 'package:kaka_mobile/features/import/xlsx_writer.dart';

void main() {
  const dir = '../../docs/import-templates';
  Directory(dir).createSync(recursive: true);
  File('$dir/${ImportTemplates.simpleFile}').writeAsBytesSync(XlsxWriter.write(ImportTemplates.simple()));
  File('$dir/${ImportTemplates.fullFile}').writeAsBytesSync(XlsxWriter.write(ImportTemplates.full()));
  stdout.writeln('wrote $dir/${ImportTemplates.simpleFile}, ${ImportTemplates.fullFile}');
}
