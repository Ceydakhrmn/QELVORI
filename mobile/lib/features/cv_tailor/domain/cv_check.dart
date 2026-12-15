/// Whether a text looks like a CV before it is sent to the AI, so a note picked by mistake (a shopping
/// list, weekend plans) does not use up one of the user's AI uses. Checked on the device only; an
/// uploaded file is read on the server and is not checked here.
library;

import 'cv_keywords.dart';

/// Shorter than this, a text is not a CV, whatever it says.
const minCvLength = 150;

/// Section names a CV has, in English and Turkish, as [keywordTokens] writes them (lower case, no accents).
const _sections = {
  'summary', 'profile', 'objective', 'experience', 'employment', 'education', 'skills', 'projects', //
  'certifications', 'certificates', 'languages', 'internship', 'internships', 'volunteering', 'publications', //
  'awards', 'references', 'ozet', 'hakkimda', 'profil', 'deneyim', 'deneyimler', 'egitim', 'yetenekler', //
  'beceriler', 'yetkinlikler', 'projeler', 'sertifikalar', 'diller', 'staj', 'stajlar', 'referanslar', //
};

final _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+');
final _phone = RegExp(r'\+?\d[\d ()-]{8,}\d');
final _profileLink = RegExp(r'linkedin\.com|github\.com|gitlab\.com', caseSensitive: false);
final _dateRange = RegExp(
  r'\b(19|20)\d{2}\s*[-–—]\s*((19|20)\d{2}|present|current|now|today|g[uü]n[uü]m[uü]z|devam)',
  caseSensitive: false,
);

/// A CV is long enough and shows at least two of these: CV section names (each one counts), contact
/// details (an email, a phone number, a LinkedIn or GitHub link) and a date range such as "2021 – Present".
bool looksLikeCv(String text) {
  final trimmed = text.trim();
  if (trimmed.length < minCvLength) {
    return false;
  }
  final sections = keywordTokens(trimmed).where(_sections.contains).toSet().length;
  final contact = _email.hasMatch(trimmed) || _phone.hasMatch(trimmed) || _profileLink.hasMatch(trimmed);
  final dates = _dateRange.hasMatch(trimmed);
  return sections + (contact ? 1 : 0) + (dates ? 1 : 0) >= 2;
}
