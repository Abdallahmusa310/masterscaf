// lib/features/reports/data/report_excel.dart
import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:masterscaf/features/attendance/data/attendance_detail_row.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const _xlsxMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// Builds the .xlsx bytes: one header row, then one row per employee per day.
/// Late p, Early, Early p, Absent p, OT Time and ATT_Time are left empty.
List<int> buildAttendanceReport({required List<AttendanceDetailRow> rows}) {
  final dateFmt = DateFormat('yyyy-MM-dd');
  final timeFmt = DateFormat('HH:mm');
  final excel = Excel.createExcel();
  const sheetName = 'Attendance';
  excel.rename('Sheet1', sheetName);
  final sheet = excel[sheetName];

  void put(int col, int row, CellValue value, [CellStyle? style]) {
    sheet.updateCell(
      CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
      value,
      cellStyle: style,
    );
  }

  final headerStyle = CellStyle(
    bold: true,
    fontColorHex: ExcelColor.fromHexString('#111111'),
    backgroundColorHex: ExcelColor.fromHexString('#F58220'),
    horizontalAlign: HorizontalAlign.Center,
  );

  const headers = [
    'Name',
    'week',
    'Date',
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
  for (var c = 0; c < headers.length; c++) {
    put(c, 0, TextCellValue(headers[c]), headerStyle);
  }

  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    final row = i + 1;
    put(0, row, TextCellValue(r.name));
    put(1, row, TextCellValue(r.weekDay));
    put(2, row, TextCellValue(dateFmt.format(r.workDate)));
    if (r.checkIn != null) {
      put(3, row, TextCellValue(timeFmt.format(r.checkIn!)));
    }
    if (r.checkOut != null) {
      put(4, row, TextCellValue(timeFmt.format(r.checkOut!)));
    }
    if (r.lateMinutes != null) put(5, row, IntCellValue(r.lateMinutes!));
    // 6 Late p, 7 Early, 8 Early p: left empty
    if (r.isAbsent) put(9, row, IntCellValue(1));
    // 10 Absent p: left empty
    if (r.exception != null) put(11, row, TextCellValue(r.exception!));
    // 12 OT Time: left empty
    if (r.workMinutes != null) put(13, row, IntCellValue(r.workMinutes!));
    // 14 ATT_Time: left empty
  }

  const widths = [
    26.0,
    8.0,
    12.0,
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
  for (var c = 0; c < widths.length; c++) {
    sheet.setColumnWidth(c, widths[c]);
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
