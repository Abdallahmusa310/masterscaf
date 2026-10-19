// lib/features/reports/data/report_excel.dart
import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:masterscaf/features/attendance/data/attendance_report_row.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const _xlsxMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// Builds the .xlsx bytes: a small title block, then one row per employee.
List<int> buildAttendanceReport({
  required List<AttendanceReportRow> rows,
  required DateTime from,
  required DateTime to,
  String? department,
}) {
  final fmt = DateFormat('yyyy-MM-dd');
  final excel = Excel.createExcel();
  const sheetName = 'Attendance report';
  excel.rename('Sheet1', sheetName);
  final sheet = excel[sheetName];

  void put(int col, int row, CellValue value, [CellStyle? style]) {
    sheet.updateCell(
      CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
      value,
      cellStyle: style,
    );
  }

  final titleStyle = CellStyle(bold: true, fontSize: 14);
  final headerStyle = CellStyle(
    bold: true,
    fontColorHex: ExcelColor.fromHexString('#111111'),
    backgroundColorHex: ExcelColor.fromHexString('#F58220'),
    horizontalAlign: HorizontalAlign.Center,
  );

  put(
    0,
    0,
    TextCellValue('MasterScaff Attendance - Attendance report'),
    titleStyle,
  );
  put(0, 1, TextCellValue('Period: ${fmt.format(from)} to ${fmt.format(to)}'));
  put(0, 2, TextCellValue('Department: ${department ?? 'All departments'}'));

  const headers = [
    'Employee ID',
    'Name',
    'Department',
    'Working days',
    'Attended days',
    'Late days',
    'Absent days',
    'On leave days',
    'Missing check-outs',
    'Worked hours',
  ];
  const headerRow = 4;
  for (var c = 0; c < headers.length; c++) {
    put(c, headerRow, TextCellValue(headers[c]), headerStyle);
  }

  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    final row = headerRow + 1 + i;
    put(0, row, TextCellValue(r.employeeCode ?? ''));
    put(1, row, TextCellValue(r.name));
    put(2, row, TextCellValue(r.departmentName ?? ''));
    put(3, row, IntCellValue(r.workingDays));
    put(4, row, IntCellValue(r.attendedDays));
    put(5, row, IntCellValue(r.lateDays));
    put(6, row, IntCellValue(r.absentDays));
    put(7, row, IntCellValue(r.leaveDays));
    put(8, row, IntCellValue(r.missingCheckouts));
    put(9, row, DoubleCellValue((r.workedMinutes / 60 * 10).round() / 10));
  }

  const widths = [14.0, 26.0, 20.0, 14.0, 14.0, 11.0, 12.0, 14.0, 18.0, 14.0];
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
