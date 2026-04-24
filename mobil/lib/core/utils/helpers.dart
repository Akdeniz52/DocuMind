import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_colors.dart';

/// Maps backend `DocumentStatus` int to a Turkish UI label.
String getStatusLabel(int status) {
  switch (status) {
    case 0:
      return 'Bekliyor';
    case 1:
      return 'İşleniyor';
    case 2:
      return 'Tamamlandı';
    case 3:
      return 'Hata';
    default:
      return 'Bilinmiyor';
  }
}

/// Maps backend `DocumentStatus` int to its semantic colour.
Color getStatusColor(int status) {
  switch (status) {
    case 0:
      return AppColors.statusPending;
    case 1:
      return AppColors.statusProcessing;
    case 2:
      return AppColors.statusCompleted;
    case 3:
      return AppColors.statusFailed;
    default:
      return AppColors.statusPending;
  }
}

/// Returns a tinted icon for the supplied file type label ("PDF" | "DOCX").
Icon getFileIcon(String fileType, {double size = 28}) {
  final upper = fileType.toUpperCase();
  if (upper == 'PDF') {
    return Icon(Icons.picture_as_pdf, color: AppColors.pdfRed, size: size);
  }
  return Icon(Icons.description, color: AppColors.docxBlue, size: size);
}

/// Parses an ISO date string and formats it as "15 Ocak 2025" in Turkish.
String formatDate(String dateStr) {
  try {
    final parsed = DateTime.parse(dateStr).toLocal();
    return DateFormat('d MMMM y', 'tr_TR').format(parsed);
  } catch (_) {
    return dateStr;
  }
}

/// Translates a DioException into a user-friendly Turkish error message.
String dioErrorToMessage(Object error) {
  if (error is DioException) {
    // Backend wraps errors in ApiResponse { success, data, message }.
    final data = error.response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Sunucu zaman aşımı. Lütfen tekrar deneyin.';
      case DioExceptionType.connectionError:
        return 'Sunucuya bağlanılamadı. İnternet bağlantınızı kontrol edin.';
      case DioExceptionType.badCertificate:
        return 'Güvenli bağlantı kurulamadı.';
      case DioExceptionType.cancel:
        return 'İstek iptal edildi.';
      case DioExceptionType.badResponse:
        final code = error.response?.statusCode;
        if (code == 401) return 'Oturumunuz sona erdi. Lütfen tekrar giriş yapın.';
        if (code == 403) return 'Bu işlem için yetkiniz yok.';
        if (code == 404) return 'Kayıt bulunamadı.';
        return 'Beklenmeyen bir hata oluştu (HTTP $code).';
      case DioExceptionType.unknown:
        return 'Bir hata oluştu. Lütfen tekrar deneyin.';
    }
  }

  return error.toString();
}
