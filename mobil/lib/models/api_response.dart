/// Mirror of the backend wrapper `ApiResponse<T> { success, data, message }`.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
  });

  final bool success;
  final T? data;
  final String message;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T? Function(dynamic raw) fromData,
  ) {
    return ApiResponse<T>(
      success: json['success'] as bool? ?? false,
      message: (json['message'] as String?) ?? '',
      data: fromData(json['data']),
    );
  }
}
