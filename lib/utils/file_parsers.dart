import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../utils/validators.dart';

class ImportedStudentRow {
  ImportedStudentRow({
    required this.name,
    required this.grade,
    required this.phone,
    required this.parentName,
    required this.batchName,
    required this.email,
    required this.valid,
  });

  String name;
  String grade;
  String phone;
  String parentName;
  String batchName;
  String email;
  bool valid;
}

class FileParsers {
  static List<List<String>> parseCsvMatrix(String text) {
    final out = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var inQuotes = false;
    final clean = text.replaceFirst(RegExp(r'^\uFEFF'), '');

    for (var i = 0; i < clean.length; i++) {
      final ch = clean[i];
      final next = i + 1 < clean.length ? clean[i + 1] : '';
      if (inQuotes) {
        if (ch == '"' && next == '"') {
          cell.write('"');
          i++;
        } else if (ch == '"') {
          inQuotes = false;
        } else {
          cell.write(ch);
        }
      } else if (ch == '"') {
        inQuotes = true;
      } else if (ch == ',') {
        row.add(cell.toString().trim());
        cell.clear();
      } else if (ch == '\r' && next == '\n') {
        row.add(cell.toString().trim());
        if (row.any((c) => c.isNotEmpty)) out.add(row);
        row = [];
        cell.clear();
        i++;
      } else if (ch == '\n' || ch == '\r') {
        row.add(cell.toString().trim());
        if (row.any((c) => c.isNotEmpty)) out.add(row);
        row = [];
        cell.clear();
      } else {
        cell.write(ch);
      }
    }
    row.add(cell.toString().trim());
    if (row.any((c) => c.isNotEmpty)) out.add(row);
    return out;
  }

  /// Parses an `.xlsx` file into a 2D string matrix using `archive` + `xml`.
  static List<List<String>> parseXlsxMatrix(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final sharedStrings = <String>[];

    final ssFile = archive.findFile('xl/sharedStrings.xml');
    if (ssFile != null) {
      final ssXml = XmlDocument.parse(utf8.decode(ssFile.content as List<int>));
      for (final si in ssXml.findAllElements('si')) {
        final text = si.findAllElements('t').map((e) => e.innerText).join();
        sharedStrings.add(text);
      }
    }

    ArchiveFile? sheetFile = archive.findFile('xl/worksheets/sheet1.xml');
    sheetFile ??= archive.files.cast<ArchiveFile?>().firstWhere(
          (f) =>
              f != null &&
              f.name.startsWith('xl/worksheets/sheet') &&
              f.name.endsWith('.xml'),
          orElse: () => null,
        );
    if (sheetFile == null) return const [];

    final sheetXml =
        XmlDocument.parse(utf8.decode(sheetFile.content as List<int>));
    final matrix = <List<String>>[];

    for (final rowEl in sheetXml.findAllElements('row')) {
      final rowValues = <int, String>{};
      var maxCol = -1;
      for (final cEl in rowEl.findAllElements('c')) {
        final ref = cEl.getAttribute('r') ?? '';
        final colIdx = _colRefToIndex(ref);
        final idx = colIdx >= 0 ? colIdx : (maxCol + 1);
        if (idx > maxCol) maxCol = idx;

        final type = cEl.getAttribute('t') ?? '';
        String val = '';
        if (type == 's') {
          final vEl = cEl.getElement('v');
          final sIdx = int.tryParse(vEl?.innerText ?? '');
          if (sIdx != null && sIdx >= 0 && sIdx < sharedStrings.length) {
            val = sharedStrings[sIdx];
          }
        } else if (type == 'inlineStr') {
          val = cEl.findAllElements('t').map((e) => e.innerText).join();
        } else {
          val = cEl.getElement('v')?.innerText ?? '';
        }
        rowValues[idx] = val.trim();
      }
      if (maxCol >= 0) {
        final row = List<String>.generate(
          maxCol + 1,
          (i) => rowValues[i] ?? '',
        );
        if (row.any((c) => c.isNotEmpty)) matrix.add(row);
      }
    }
    return matrix;
  }

  static int _colRefToIndex(String ref) {
    final m = RegExp(r'^([A-Za-z]+)').firstMatch(ref);
    if (m == null) return -1;
    final letters = m.group(1)!.toUpperCase();
    var idx = 0;
    for (var i = 0; i < letters.length; i++) {
      idx = idx * 26 + (letters.codeUnitAt(i) - 64);
    }
    return idx - 1;
  }

  /// Extracts readable text from a PDF file (inflating FlateDecode streams when possible).
  static String extractPdfText(Uint8List bytes) {
    final rawLatin = latin1.decode(bytes, allowInvalid: true);
    final chunks = <String>[];

    // Inflate compressed PDF streams
    final streamMatches = RegExp(
      r'stream\r?\n([\s\S]*?)\r?\nendstream',
    ).allMatches(rawLatin);
    for (final m in streamMatches) {
      final streamStr = m.group(1) ?? '';
      final streamBytes = latin1.encode(streamStr);
      String decoded = streamStr;
      try {
        final inflated = zlib.decode(streamBytes);
        decoded = latin1.decode(inflated, allowInvalid: true);
      } catch (_) {
        // Not zlib compressed; use raw stream
      }
      final lit = _extractPdfLiterals(decoded);
      if (lit.isNotEmpty) chunks.add(lit);
    }

    if (chunks.isEmpty) {
      final fallback = _extractPdfLiterals(rawLatin);
      if (fallback.isNotEmpty) return fallback;
      return rawLatin.replaceAll(RegExp(r'[^\x20-\x7E\r\n]+'), ' ');
    }
    return chunks.join('\n');
  }

  static String _extractPdfLiterals(String src) {
    final buf = StringBuffer();
    final matches =
        RegExp(r'\(([^()\\]*(?:\\.[^()\\]*)*)\)').allMatches(src);
    for (final m in matches) {
      final txt = (m.group(1) ?? '')
          .replaceAll(r'\n', '\n')
          .replaceAll(r'\r', ' ')
          .replaceAll(r'\t', ' ')
          .replaceAll(r'\(', '(')
          .replaceAll(r'\)', ')')
          .replaceAll(r'\\', r'\');
      if (txt.trim().isNotEmpty) {
        buf.write(txt);
        buf.write(' ');
      }
    }
    // Also decode hex-encoded PDF text strings (<...>)
    final hexMatches = RegExp(r'<([0-9A-Fa-f\s]{2,})>').allMatches(src);
    for (final m in hexMatches) {
      final hex = (m.group(1) ?? '').replaceAll(RegExp(r'\s+'), '');
      if (hex.length < 4 || hex.length.isOdd) continue;
      final bytes = <int>[];
      for (var i = 0; i < hex.length; i += 2) {
        bytes.add(int.parse(hex.substring(i, i + 2), radix: 16));
      }
      String decoded = '';
      if (bytes.length >= 4 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
        final codeUnits = <int>[];
        for (var i = 2; i + 1 < bytes.length; i += 2) {
          codeUnits.add((bytes[i] << 8) | bytes[i + 1]);
        }
        decoded = String.fromCharCodes(codeUnits);
      } else {
        decoded = String.fromCharCodes(
          bytes.where((b) => b == 10 || b == 13 || (b >= 32 && b <= 126)),
        );
      }
      if (decoded.trim().isNotEmpty) {
        buf.write(decoded);
        buf.write(' ');
      }
    }
    return buf.toString();
  }

  static List<ImportedStudentRow> mapMatrixToStudentRows(
    List<List<String>> matrix,
  ) {
    if (matrix.isEmpty) return const [];
    String norm(String s) => s
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();

    final firstNorm = matrix.first.map(norm).toList();
    final hasHeader = firstNorm.any(
      (h) =>
          h.contains('student') ||
          h.contains('name') ||
          h.contains('phone') ||
          h.contains('class') ||
          h.contains('grade'),
    );

    int findIdx(List<String> patterns, int fallback) {
      if (!hasHeader) return fallback;
      for (final p in patterns) {
        final exact = firstNorm.indexWhere((h) => h == p);
        if (exact >= 0) return exact;
      }
      for (final p in patterns) {
        final partial = firstNorm.indexWhere((h) => h.contains(p));
        if (partial >= 0) return partial;
      }
      return fallback;
    }

    final nameCol = findIdx(['student name', 'student', 'full name', 'name'], 0);
    final classCol = findIdx(['class', 'grade', 'std'], 1);
    final phoneCol = findIdx(
      ['parent phone', 'guardian phone', 'phone', 'mobile', 'contact'],
      2,
    );
    final parentCol = findIdx(
      ['parent name', 'guardian name', 'parent', 'guardian', 'father', 'mother'],
      3,
    );
    final batchCol = hasHeader
        ? firstNorm.indexWhere(
            (h) => ['batch', 'stream', 'course', 'group']
                .any((p) => h == p || h.contains(p)),
          )
        : -1;
    final emailCol = hasHeader
        ? firstNorm.indexWhere((h) => h.contains('email') || h.contains('gmail'))
        : -1;

    String colAt(List<String> cols, int idx) =>
        (idx >= 0 && idx < cols.length) ? cols[idx].trim() : '';

    final dataRows = hasHeader ? matrix.skip(1) : matrix;
    return dataRows
        .map((cols) {
          final name = colAt(cols, nameCol);
          final gradeRaw = colAt(cols, classCol);
          final grade = gradeRaw.isEmpty ? 'Class 10' : gradeRaw;
          final rawPhone =
              colAt(cols, phoneCol).replaceAll(RegExp(r'\D'), '');
          final parentName = parentCol >= 0 ? colAt(cols, parentCol) : '';
          final batchName = batchCol >= 0 ? colAt(cols, batchCol) : '';
          final email = emailCol >= 0 ? colAt(cols, emailCol) : '';
          final phoneOk = SkyoreValidators.phoneRe.hasMatch(rawPhone);
          final nameOk = name.isNotEmpty;
          return ImportedStudentRow(
            name: name,
            grade: grade,
            phone: rawPhone,
            parentName: parentName,
            batchName: batchName,
            email: email,
            valid: nameOk && phoneOk,
          );
        })
        .where(
          (r) =>
              r.name.isNotEmpty ||
              r.phone.isNotEmpty ||
              r.parentName.isNotEmpty,
        )
        .toList();
  }
}
