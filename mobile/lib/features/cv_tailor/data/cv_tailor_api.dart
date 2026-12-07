import 'package:dio/dio.dart';

import '../domain/cv_tailoring.dart';

/// The CV Tailor endpoint; used by the signed-in and the guest AI repositories.
const cvTailorPath = '/api/v1/ai/cv/tailor';

/// The multipart form for [cvTailorPath]: text fields and the picked files.
FormData cvTailorForm(CvTailorInput input) {
  final text = input.jobPostingText?.trim() ?? '';
  final cv = input.cvMarkdown?.trim() ?? '';
  return FormData.fromMap({
    if (text.isNotEmpty) 'jobPostingText': text,
    if (cv.isNotEmpty) 'cvMarkdown': cv,
    if (input.jobPostingImage case final image?)
      'jobPostingImage': MultipartFile.fromBytes(image.bytes, filename: image.name),
    if (cv.isEmpty && input.cvFile != null)
      'cvFile': MultipartFile.fromBytes(input.cvFile!.bytes, filename: input.cvFile!.name),
  });
}

/// Posts [input] and reads the tailoring.
Future<CvTailoring> postCvTailor(Dio dio, CvTailorInput input) async {
  final response = await dio.post<Map<String, dynamic>>(
    cvTailorPath,
    data: cvTailorForm(input),
    options: Options(sendTimeout: const Duration(minutes: 1), receiveTimeout: cvTailorTimeout),
  );
  return CvTailoring.fromJson(response.data!);
}
