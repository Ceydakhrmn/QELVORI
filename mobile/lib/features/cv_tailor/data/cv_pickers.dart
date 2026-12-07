import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/cv_tailoring.dart';

/// Where a job posting picture comes from.
enum PictureSource { gallery, camera }

/// Picks a job posting picture and a CV file; tests replace it, since the platform pickers cannot run there.
class CvPickers {
  const CvPickers();

  /// A picture, made smaller so it uploads quickly and stays under the server's 5 MB.
  Future<CvUpload?> picture(PictureSource source) async {
    final file = await ImagePicker().pickImage(
      source: source == PictureSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 85,
    );
    if (file == null) {
      return null;
    }
    return CvUpload(name: file.name, bytes: await file.readAsBytes());
  }

  /// A CV file: PDF, DOCX, Markdown or plain text.
  Future<CvUpload?> cvFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'docx', 'md', 'markdown', 'txt'],
    );
    if (file == null) {
      return null;
    }
    return CvUpload(name: file.name, bytes: await file.readAsBytes());
  }
}

final cvPickersProvider = Provider<CvPickers>((ref) => const CvPickers());
