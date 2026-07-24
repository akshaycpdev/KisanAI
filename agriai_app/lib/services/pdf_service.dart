import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfService {
  static Future<void> generateReport({
    required String crop,
    required String disease,
    required double confidence,
    required int inference,
    required String description,
    required List symptoms,
    required List treatment,
    required List prevention,
    required File image,
  }) async {
    final pdf = pw.Document();

    final imageBytes = image.readAsBytesSync();
    final pdfImage = pw.MemoryImage(imageBytes);

    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Center(
            child: pw.Text(
              "AgriAI Plant Disease Report",
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),

          pw.SizedBox(height: 20),

          pw.Image(
            pdfImage,
            height: 220,
          ),

          pw.SizedBox(height: 20),

          pw.Text("Crop: $crop"),
          pw.Text("Disease: $disease"),
          pw.Text("Confidence: ${confidence.toStringAsFixed(2)}%"),
          pw.Text("Inference: $inference ms"),

          pw.Divider(),

          pw.Text(
            "Description",
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 18,
            ),
          ),

          pw.Text(description),

          pw.SizedBox(height: 20),

          pw.Text(
            "Symptoms",
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 18,
            ),
          ),

          ...symptoms.map((e) => pw.Bullet(text: e.toString())),

          pw.SizedBox(height: 20),

          pw.Text(
            "Treatment",
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 18,
            ),
          ),

          ...treatment.map((e) => pw.Bullet(text: e.toString())),

          pw.SizedBox(height: 20),

          pw.Text(
            "Prevention",
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 18,
            ),
          ),

          ...prevention.map((e) => pw.Bullet(text: e.toString())),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
    );
  }
}