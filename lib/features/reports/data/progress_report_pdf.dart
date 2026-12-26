import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../milestones/domain/models.dart';
import '../domain/progress_report.dart';

final class ProgressReportPdf {
  const ProgressReportPdf();

  Future<Uint8List> generate(ProgressReport report) async {
    final document = pw.Document();
    final dateFormat = DateFormat.yMMMd();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          pw.Text(
            'PlayPath Progress Report',
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#68529A'),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Family development journal - not a screening tool or diagnosis.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 18),
          _sectionTitle('Child profile'),
          pw.Text('Name: ${_pdfText(report.child.name)}'),
          pw.Text('Age: ${report.child.formattedAge(now: report.generatedAt)}'),
          pw.Text(
            'Date of birth: ${dateFormat.format(report.child.birthDate)}',
          ),
          pw.Text(
            'Current age group: ${report.child.currentAgeBand(now: report.generatedAt).stageTitle}',
          ),
          pw.Text('Report created: ${dateFormat.format(report.generatedAt)}'),
          pw.SizedBox(height: 18),
          _sectionTitle('Milestone progress'),
          pw.Text(
            'Includes milestones through the child\'s current age group. '
            'Upcoming means not yet recorded as emerging or achieved.',
          ),
          pw.SizedBox(height: 10),
          for (final domain in DevelopmentalDomain.values) ...[
            pw.Container(
              margin: const pw.EdgeInsets.only(top: 8, bottom: 4),
              child: pw.Text(
                domain.label,
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#68529A'),
                ),
              ),
            ),
            for (final status in MilestoneStatus.values) ...[
              pw.Text(
                '${status.label} (${report.milestonesFor(domain, status).length})',
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              if (report.milestonesFor(domain, status).isEmpty)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 8, bottom: 4),
                  child: pw.Text('None recorded.'),
                )
              else
                for (final item in report.milestonesFor(domain, status))
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(
                      left: 8,
                      top: 2,
                      bottom: 4,
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          '${_pdfText(item.milestone.title)} - ${_pdfText(item.milestone.ageBand.shortLabel)}',
                          style: const pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(_pdfText(item.milestone.description)),
                        if (item.progress.achievedDate != null)
                          pw.Text(
                            'Recorded: ${dateFormat.format(item.progress.achievedDate!)}',
                          ),
                        if (item.progress.note.isNotEmpty)
                          pw.Text(
                            'Caregiver note: ${_pdfText(item.progress.note)}',
                          ),
                      ],
                    ),
                  ),
            ],
          ],
          pw.SizedBox(height: 18),
          _sectionTitle('Parent and caregiver observations'),
          if (report.observations.isEmpty)
            pw.Text('No observations recorded.')
          else
            for (final entry in report.observations)
              pw.Container(
                margin: const pw.EdgeInsets.only(top: 8),
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F5F1FA'),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      _pdfText(entry.title),
                      style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      _pdfText(
                        '${dateFormat.format(entry.date)} - ${entry.domain.label} - ${entry.authorName} (${entry.authorRole.label})',
                      ),
                    ),
                    if (entry.note.isNotEmpty) pw.Text(_pdfText(entry.note)),
                  ],
                ),
              ),
          pw.SizedBox(height: 18),
          pw.Text(
            'PlayPath is a family tracking aid. Children grow at different rates. '
            'For developmental questions or concerns, speak with a qualified health professional.',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );

    return document.save();
  }

  pw.Widget _sectionTitle(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Text(
      title,
      style: const pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold),
    ),
  );

  String _pdfText(String value) {
    return value
        .replaceAll('\u2013', '-')
        .replaceAll('\u2014', '-')
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll('\u201c', '"')
        .replaceAll('\u201d', '"');
  }
}
