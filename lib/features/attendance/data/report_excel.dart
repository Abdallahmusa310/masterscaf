// lib/features/reports/data/report_excel.dart
import 'dart:io';
import 'dart:math' as math;
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:masterscaf/features/attendance/data/attendance_detail_row.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const _xlsxMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

const _headers = [
  'Date',
  'Name',
  'week',
  'Clock In',
  'Clock Out',
  'Late',
  'Late p',
  'Early',
  'Early p',
  'Absent',
  'Absent p',
  'exception',
  'OT Time',
  'Work Time',
  'ATT_Time',
];

const _widths = [
  12.0,
  26.0,
  8.0,
  11.0,
  11.0,
  8.0,
  9.0,
  8.0,
  9.0,
  9.0,
  10.0,
  22.0,
  10.0,
  11.0,
  10.0,
];

/// Excel sheet names: max 31 chars, no [ ] : * ? / \, no edge apostrophes,
/// unique (case-insensitive).
String _uniqueSheetName(String name, String? code, Set<String> used) {
  var base = name
      .replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ')
      .replaceAll(RegExp(r"^'+|'+$"), '')
      .trim();
  if (base.isEmpty) base = 'Employee';

  String cut(String suffix) {
    final room = 31 - suffix.length;
    return base.substring(0, math.min(base.length, room)).trim() + suffix;
  }

  var candidate = cut('');
  if (!used.contains(candidate.toLowerCase())) {
    used.add(candidate.toLowerCase());
    return candidate;
  }

  if (code != null && code.trim().isNotEmpty) {
    candidate = cut(' ${code.trim()}');
    if (!used.contains(candidate.toLowerCase())) {
      used.add(candidate.toLowerCase());
      return candidate;
    }
  }

  var n = 2;
  while (true) {
    candidate = cut(' $n');
    if (!used.contains(candidate.toLowerCase())) {
      used.add(candidate.toLowerCase());
      return candidate;
    }
    n++;
  }
}

/// Builds the .xlsx bytes: one tab per employee, one row per day,
/// every cell (even empty ones) has thin borders like a table.
/// Late p, Early, Early p, Absent p, OT Time and ATT_Time are left empty.
List<int> buildAttendanceReport({required List<AttendanceDetailRow> rows}) {
  final dateFmt = DateFormat('yyyy-MM-dd');
  final timeFmt = DateFormat('HH:mm');
  final excel = Excel.createExcel();

  final border = Border(
    borderStyle: BorderStyle.Thin,
    borderColorHex: ExcelColor.fromHexString('#000000'),
  );

  final headerStyle = CellStyle(
    bold: true,
    fontColorHex: ExcelColor.fromHexString('#111111'),
    backgroundColorHex: ExcelColor.fromHexString('#F58220'),
    horizontalAlign: HorizontalAlign.Center,
    leftBorder: border,
    rightBorder: border,
    topBorder: border,
    bottomBorder: border,
  );

  final cellStyle = CellStyle(
    horizontalAlign: HorizontalAlign.Center,
    leftBorder: border,
    rightBorder: border,
    topBorder: border,
    bottomBorder: border,
  );

  // Group rows by employee, keeping the order the server returned them in.
  final byEmployee = <String, List<AttendanceDetailRow>>{};
  for (final r in rows) {
    byEmployee.putIfAbsent(r.employeeId, () => []).add(r);
  }

  final usedNames = <String>{};
  var firstSheet = true;

  for (final entry in byEmployee.entries) {
    final days = entry.value;
    final first = days.first;
    final sheetName = _uniqueSheetName(
      first.name,
      first.employeeCode,
      usedNames,
    );

    if (firstSheet) {
      excel.rename('Sheet1', sheetName);
      firstSheet = false;
    }
    final sheet = excel[sheetName];

    void put(int col, int row, CellValue value, CellStyle style) {
      sheet.updateCell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
        value,
        cellStyle: style,
      );
    }

    for (var c = 0; c < _headers.length; c++) {
      put(c, 0, TextCellValue(_headers[c]), headerStyle);
    }

    for (var i = 0; i < days.length; i++) {
      final r = days[i];
      final row = i + 1;

      // Every column gets a value (empty text when there is nothing),
      // so the border is drawn on every cell.
      final values = <CellValue>[
        TextCellValue(dateFmt.format(r.workDate)), // 0 Date
        TextCellValue(r.name), // 1 Name
        TextCellValue(r.weekDay), // 2 week
        TextCellValue(r.checkIn == null ? '' : timeFmt.format(r.checkIn!)),
        TextCellValue(r.checkOut == null ? '' : timeFmt.format(r.checkOut!)),
        r.lateMinutes == null
            ? TextCellValue('')
            : IntCellValue(r.lateMinutes!), // 5 Late
        TextCellValue(''), // 6 Late p
        TextCellValue(''), // 7 Early
        TextCellValue(''), // 8 Early p
        r.isAbsent ? IntCellValue(1) : TextCellValue(''), // 9 Absent
        TextCellValue(''), // 10 Absent p
        TextCellValue(r.exception ?? ''), // 11 exception
        TextCellValue(''), // 12 OT Time
        r.workMinutes == null
            ? TextCellValue('')
            : IntCellValue(r.workMinutes!), // 13 Work Time
        TextCellValue(''), // 14 ATT_Time
      ];

      for (var c = 0; c < values.length; c++) {
        put(c, row, values[c], cellStyle);
      }
    }

    for (var c = 0; c < _widths.length; c++) {
      sheet.setColumnWidth(c, _widths[c]);
    }
  }

  final bytes = excel.encode();
  if (bytes == null) throw StateError('Could not build the Excel file');
  return bytes;
}

/// Writes the file to the app cache and opens the system share sheet
/// (WhatsApp, Drive, email...). No storage permission needed.
Future<void> shareReportFile(List<int> bytes, String fileName) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: _xlsxMime)],
      subject: fileName,
    ),
  );
}
