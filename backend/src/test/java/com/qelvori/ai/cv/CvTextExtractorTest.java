package com.qelvori.ai.cv;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.qelvori.ai.exception.InvalidAiRequestException;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.pdmodel.PDPageContentStream;
import org.apache.pdfbox.pdmodel.font.PDType1Font;
import org.apache.pdfbox.pdmodel.font.Standard14Fonts;
import org.apache.poi.xwpf.usermodel.XWPFDocument;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;

class CvTextExtractorTest {

    @Test
    void aPdfBecomesMarkdownWithHeadingsAndBullets() throws IOException {
        byte[] pdf = pdf("Ceyda Kahraman", "EXPERIENCE", "• Built REST services for the payments",
                "team, cutting response time by 40%.", "• Mentored two interns.", "Skills", "Java, Spring Boot");

        String markdown = CvTextExtractor.extract(new MockMultipartFile("cvFile", "cv.pdf", "application/pdf", pdf));

        assertThat(markdown).isEqualTo("""
                # Ceyda Kahraman

                ## EXPERIENCE

                - Built REST services for the payments team, cutting response time by 40%.
                - Mentored two interns.

                ## Skills

                Java, Spring Boot""");
    }

    @Test
    void aDocxKeepsItsHeadingsAndBullets() throws IOException {
        XWPFDocument document = new XWPFDocument();
        document.createParagraph().createRun().setText("Ceyda Kahraman");
        var heading = document.createParagraph();
        heading.setStyle("Heading1");
        heading.createRun().setText("Experience");
        document.createParagraph().createRun().setText("• Built REST services.");
        var listItem = document.createParagraph();
        listItem.setStyle("ListBullet");
        listItem.createRun().setText("Mentored two interns.");
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        document.write(out);
        document.close();

        String markdown = CvTextExtractor.extract(new MockMultipartFile("cvFile", "cv.docx",
                "application/vnd.openxmlformats-officedocument.wordprocessingml.document", out.toByteArray()));

        assertThat(markdown).isEqualTo("""
                Ceyda Kahraman

                ## Experience

                - Built REST services.
                - Mentored two interns.""");
    }

    @Test
    void markdownIsTakenAsItIsAndOtherFilesAreRefused() {
        String md = "# CV\n\n- Java\n";
        assertThat(CvTextExtractor.extract(
                new MockMultipartFile("cvFile", "cv.md", "text/markdown", md.getBytes(StandardCharsets.UTF_8))))
                .isEqualTo("# CV\n\n- Java");
        assertThatThrownBy(() -> CvTextExtractor.extract(
                new MockMultipartFile("cvFile", "cv.png", "image/png", new byte[] {1, 2})))
                .isInstanceOf(InvalidAiRequestException.class)
                .hasMessage("Upload your CV as a PDF, DOCX or Markdown file.");
        assertThatThrownBy(() -> CvTextExtractor.extract(
                new MockMultipartFile("cvFile", "cv.pdf", "application/pdf", "not a pdf".getBytes())))
                .isInstanceOf(InvalidAiRequestException.class)
                .hasMessageContaining("could not be read");
    }

    @Test
    void aPdfWithoutTextIsRefused() throws IOException {
        assertThatThrownBy(() -> CvTextExtractor.extract(
                new MockMultipartFile("cvFile", "scan.pdf", "application/pdf", pdf())))
                .isInstanceOf(InvalidAiRequestException.class)
                .hasMessageContaining("scanned picture");
    }

    static byte[] pdf(String... lines) throws IOException {
        try (PDDocument document = new PDDocument()) {
            PDPage page = new PDPage();
            document.addPage(page);
            try (PDPageContentStream content = new PDPageContentStream(document, page)) {
                if (lines.length > 0) {
                    content.beginText();
                    content.setFont(new PDType1Font(Standard14Fonts.FontName.HELVETICA), 11);
                    content.setLeading(14);
                    content.newLineAtOffset(50, 700);
                    for (String line : lines) {
                        content.showText(line);
                        content.newLine();
                    }
                    content.endText();
                }
            }
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            document.save(out);
            return out.toByteArray();
        }
    }
}
