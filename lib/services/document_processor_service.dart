import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf_pdf;
import 'package:docx_to_text/docx_to_text.dart';

class DocumentProcessorService {
  /// Extract text from various document formats using file path
  static Future<String> extractText(String filePath) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      throw Exception('File does not exist');
    }

    final extension = filePath.toLowerCase().split('.').last;
    
    switch (extension) {
      case 'pdf':
        return await _extractFromPDF(file);
      case 'docx':
      case 'doc':
        return await _extractFromWord(file);
      case 'txt':
        return await _extractFromText(file);
      default:
        throw Exception('Unsupported file format: $extension');
    }
  }

  /// Extract text from document bytes (for web platform)
  static Future<String> extractTextFromBytes(Uint8List bytes, String fileName) async {
    final extension = fileName.toLowerCase().split('.').last;
    print('Debug: File name: $fileName, detected extension: $extension');
    
    switch (extension) {
      case 'pdf':
        print('Debug: Processing as PDF');
        return await _extractFromPDFBytes(bytes);
      case 'docx':
      case 'doc':
        print('Debug: Processing as Word document');
        return await _extractFromWordBytes(bytes);
      case 'txt':
        print('Debug: Processing as text file');
        return await _extractFromTextBytes(bytes);
      default:
        print('Debug: Unsupported format: $extension');
        throw Exception('Unsupported file format: $extension');
    }
  }

  /// Extract text from PDF files
  static Future<String> _extractFromPDF(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final document = sf_pdf.PdfDocument(inputBytes: bytes);
      
      String extractedText = '';
      sf_pdf.PdfTextExtractor extractor = sf_pdf.PdfTextExtractor(document);
      
      for (int i = 0; i < document.pages.count; i++) {
        String pageText = extractor.extractText(startPageIndex: i, endPageIndex: i);
        extractedText += pageText + '\n';
      }
      
      document.dispose();
      
      return extractedText.trim();
    } catch (e) {
      throw Exception('Failed to extract text from PDF: $e');
    }
  }

  /// Extract text from Word documents
  static Future<String> _extractFromWord(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final text = docxToText(bytes);
      return text?.trim() ?? '';
    } catch (e) {
      throw Exception('Failed to extract text from Word document: $e');
    }
  }

  /// Extract text from plain text files
  static Future<String> _extractFromText(File file) async {
    try {
      return await file.readAsString();
    } catch (e) {
      throw Exception('Failed to read text file: $e');
    }
  }

  /// Clean and normalize extracted text
  static String cleanText(String text) {
    print('Debug: Original text length before cleaning: ${text.length}');
    print('Debug: Original text preview: ${text.length > 200 ? text.substring(0, 200) : text}');
    
    // Remove excessive whitespace but preserve line breaks
    text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
    
    // Only remove very problematic characters, keep most text intact
    text = text.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
    
    // Normalize multiple line breaks to double line breaks
    text = text.replaceAll(RegExp(r'\n\s*\n\s*\n+'), '\n\n');
    
    final cleanedText = text.trim();
    print('Debug: Cleaned text length: ${cleanedText.length}');
    return cleanedText;
  }

  /// Split text into pages based on estimated page capacity
  static List<String> splitTextIntoPages(String text, {
    int maxWordsPerPage = 500,
  }) {
    final words = text.split(' ');
    final pages = <String>[];
    
    for (int i = 0; i < words.length; i += maxWordsPerPage) {
      final endIndex = (i + maxWordsPerPage < words.length) 
          ? i + maxWordsPerPage 
          : words.length;
      
      final pageWords = words.sublist(i, endIndex);
      pages.add(pageWords.join(' '));
    }
    
    return pages;
  }

  /// Get document statistics
  static Map<String, dynamic> getDocumentStats(String text) {
    final words = text.split(' ').where((word) => word.isNotEmpty).toList();
    final sentences = text.split(RegExp(r'[.!?]')).where((s) => s.trim().isNotEmpty).toList();
    final paragraphs = text.split('\n').where((p) => p.trim().isNotEmpty).toList();
    
    return {
      'characters': text.length,
      'words': words.length,
      'sentences': sentences.length,
      'paragraphs': paragraphs.length,
      'estimated_pages': (words.length / 500).ceil(), // Rough estimate
    };
  }

  // Bytes-based extraction methods for web platform
  
  /// Extract text from PDF bytes
  static Future<String> _extractFromPDFBytes(Uint8List bytes) async {
    try {
      print('Debug: Processing PDF bytes, length: ${bytes.length}');
      final document = sf_pdf.PdfDocument(inputBytes: bytes);
      print('Debug: PDF document created, pages: ${document.pages.count}');
      String text = '';
      
      for (int i = 0; i < document.pages.count; i++) {
        final page = document.pages[i];
        String pageText = sf_pdf.PdfTextExtractor(document).extractText(startPageIndex: i, endPageIndex: i);
        print('Debug: Page $i text length: ${pageText.length}');
        text += pageText;
        text += '\n';
      }
      
      document.dispose();
      print('Debug: Raw PDF text length: ${text.length}');
      final cleanedText = cleanText(text);
      print('Debug: Final cleaned text length: ${cleanedText.length}');
      
      // Fallback: if cleaning removed everything, return raw text
      if (cleanedText.isEmpty && text.isNotEmpty) {
        print('Debug: Cleaning removed all text, returning raw text');
        return text.trim();
      }
      
      return cleanedText;
    } catch (e) {
      print('Debug: PDF extraction error: $e');
      throw Exception('Failed to extract text from PDF: $e');
    }
  }

  /// Extract text from Word document bytes  
  static Future<String> _extractFromWordBytes(Uint8List bytes) async {
    try {
      print('Debug: Processing Word bytes, length: ${bytes.length}');
      final text = docxToText(bytes);
      print('Debug: Word raw text length: ${text?.length ?? 0}');
      final rawText = text ?? '';
      final cleanedText = cleanText(rawText);
      print('Debug: Word cleaned text length: ${cleanedText.length}');
      
      // Fallback: if cleaning removed everything, return raw text
      if (cleanedText.isEmpty && rawText.isNotEmpty) {
        print('Debug: Cleaning removed all text, returning raw text');
        return rawText.trim();
      }
      
      return cleanedText;
    } catch (e) {
      print('Debug: Word extraction error: $e');
      throw Exception('Failed to extract text from Word document: $e');
    }
  }

  /// Extract text from plain text bytes
  static Future<String> _extractFromTextBytes(Uint8List bytes) async {
    try {
      print('Debug: Processing text bytes, length: ${bytes.length}');
      final text = String.fromCharCodes(bytes);
      print('Debug: Text raw length: ${text.length}');
      final cleanedText = cleanText(text);
      print('Debug: Text cleaned length: ${cleanedText.length}');
      
      // Fallback: if cleaning removed everything, return raw text
      if (cleanedText.isEmpty && text.isNotEmpty) {
        print('Debug: Cleaning removed all text, returning raw text');
        return text.trim();
      }
      
      return cleanedText;
    } catch (e) {
      print('Debug: Text extraction error: $e');
      throw Exception('Failed to extract text from text file: $e');
    }
  }
}