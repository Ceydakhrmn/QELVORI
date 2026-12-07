package com.qelvori.ai.cv;

import com.qelvori.ai.exception.InvalidAiRequestException;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;
import org.apache.pdfbox.Loader;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.text.PDFTextStripper;
import org.apache.poi.xwpf.usermodel.IBodyElement;
import org.apache.poi.xwpf.usermodel.XWPFDocument;
import org.apache.poi.xwpf.usermodel.XWPFParagraph;
import org.apache.poi.xwpf.usermodel.XWPFTable;
import org.apache.poi.xwpf.usermodel.XWPFTableCell;
import org.apache.poi.xwpf.usermodel.XWPFTableRow;
import org.springframework.web.multipart.MultipartFile;

/**
 * Turns an uploaded CV (PDF, DOCX, Markdown or plain text) into clean Markdown: headings become
 * "## " lines, bullets become "- " items, and the lines a PDF breaks in the middle of a bullet are joined
 * again. Nothing is stored.
 */
final class CvTextExtractor {

    /** A bullet in a PDF: •, ▪, ●, ◦, -, *, – or ➢ at the start of a line. */
    private static final Pattern BULLET = Pattern.compile("^\\s*[•▪●◦‣∙·\\-*–➢►✓]\\s+");

    private CvTextExtractor() {
    }

    static String extract(MultipartFile file) {
        String name = file.getOriginalFilename() == null ? "" : file.getOriginalFilename().toLowerCase(Locale.ROOT);
        String type = file.getContentType() == null ? "" : file.getContentType().toLowerCase(Locale.ROOT);
        String text;
        try (InputStream in = file.getInputStream()) {
            if (name.endsWith(".pdf") || type.equals("application/pdf")) {
                text = pdf(in.readAllBytes());
            } else if (name.endsWith(".docx") || type.contains("wordprocessingml")) {
                text = docx(in);
            } else if (name.endsWith(".md") || name.endsWith(".markdown") || name.endsWith(".txt")
                    || type.startsWith("text/")) {
                text = new String(in.readAllBytes(), StandardCharsets.UTF_8);
            } else {
                throw new InvalidAiRequestException("Upload your CV as a PDF, DOCX or Markdown file.");
            }
        } catch (IOException | RuntimeException e) {
            if (e instanceof InvalidAiRequestException invalid) {
                throw invalid;
            }
            throw new InvalidAiRequestException("This file could not be read. Try another file or paste your CV.");
        }
        String markdown = tidy(text);
        if (markdown.isBlank()) {
            throw new InvalidAiRequestException(
                    "No text was found in this file (it may be a scanned picture). Paste your CV instead.");
        }
        return markdown;
    }

    static String pdf(byte[] bytes) throws IOException {
        try (PDDocument document = Loader.loadPDF(bytes)) {
            PDFTextStripper stripper = new PDFTextStripper();
            stripper.setSortByPosition(true);
            return pdfToMarkdown(stripper.getText(document));
        }
    }

    /**
     * A PDF gives lines only. The first line (the name) becomes the title, short lines in capitals
     * (EXPERIENCE) or a known section name become headings, bullet characters become "- ", and a line
     * that continues a bullet is joined to it.
     */
    static String pdfToMarkdown(String text) {
        List<String> out = new ArrayList<>();
        boolean inBullet = false;
        boolean named = false;
        for (String raw : text.split("\\R")) {
            String line = raw.strip();
            if (line.isEmpty()) {
                inBullet = false;
                out.add("");
                continue;
            }
            // a CV opens with the person's name: it becomes the title
            if (!named) {
                named = true;
                if (line.length() <= 60 && !line.contains("@") && !isHeading(line) && !BULLET.matcher(line).find()) {
                    out.add("# " + line);
                    out.add("");
                    continue;
                }
            }
            if (isHeading(line)) {
                inBullet = false;
                out.add("");
                out.add("## " + line);
                out.add("");
            } else if (BULLET.matcher(line).find()) {
                inBullet = true;
                out.add("- " + BULLET.matcher(line).replaceFirst(""));
            } else if (inBullet && !out.isEmpty()) {
                out.set(out.size() - 1, out.getLast() + " " + line);
            } else {
                out.add(line);
            }
        }
        return String.join("\n", out);
    }

    private static final List<String> SECTIONS = List.of("summary", "profile", "about me", "experience",
            "work experience", "professional experience", "employment", "education", "projects", "skills",
            "technical skills", "certifications", "languages", "awards", "publications", "volunteering",
            "interests", "references", "contact", "ozet", "deneyim", "is deneyimi", "egitim", "projeler",
            "yetenekler", "beceriler", "sertifikalar", "diller");

    private static boolean isHeading(String line) {
        if (line.length() > 40) {
            return false;
        }
        String folded = CvKeywords.fold(line).replaceAll("[:\\s]+$", "");
        if (SECTIONS.contains(folded)) {
            return true;
        }
        boolean hasLetter = line.chars().anyMatch(Character::isLetter);
        return hasLetter && line.length() >= 4 && line.equals(line.toUpperCase(Locale.ROOT))
                && line.chars().filter(Character::isLetter).count() >= 4 && !line.matches(".*\\d.*");
    }

    static String docx(InputStream in) throws IOException {
        try (XWPFDocument document = new XWPFDocument(in)) {
            List<String> out = new ArrayList<>();
            for (IBodyElement element : document.getBodyElements()) {
                if (element instanceof XWPFParagraph paragraph) {
                    out.add(paragraph(paragraph));
                } else if (element instanceof XWPFTable table) {
                    // CV templates often lay out with tables: each cell's paragraphs, in reading order
                    for (XWPFTableRow row : table.getRows()) {
                        for (XWPFTableCell cell : row.getTableCells()) {
                            for (XWPFParagraph paragraph : cell.getParagraphs()) {
                                out.add(paragraph(paragraph));
                            }
                        }
                    }
                }
            }
            return String.join("\n", out);
        }
    }

    private static String paragraph(XWPFParagraph paragraph) {
        String text = paragraph.getText().strip();
        if (text.isEmpty()) {
            return "";
        }
        String style = paragraph.getStyle() == null ? "" : paragraph.getStyle().toLowerCase(Locale.ROOT);
        if (style.startsWith("title")) {
            return "\n# " + text + "\n";
        }
        if (style.startsWith("heading")) {
            int level = style.replaceAll("\\D", "").isEmpty() ? 1 : Integer.parseInt(style.replaceAll("\\D", ""));
            return "\n" + "#".repeat(Math.min(level + 1, 4)) + " " + text + "\n";
        }
        // Word's list styles ("List Bullet", "List Paragraph") carry their bullets in the style
        if (paragraph.getNumID() != null || style.startsWith("list") || BULLET.matcher(text).find()) {
            return "- " + BULLET.matcher(text).replaceFirst("");
        }
        if (isHeading(text)) {
            return "\n## " + text + "\n";
        }
        return text + "\n";
    }

    /** No more than one empty line in a row, no trailing spaces. */
    static String tidy(String text) {
        return text.replace("\r\n", "\n").replaceAll("[ \\t]+\\n", "\n").replaceAll("\\n{3,}", "\n\n").strip();
    }
}
