package com.qelvori.ai.cv;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import org.junit.jupiter.api.Test;

class CvEditsTest {

    private static final String CV = """
            ## Experience

            - Built REST services for the
              payments team, cutting  response time by 40%.
            - Led the “billing” migration – on time.""";

    @Test
    void textIsFoundEvenWhenSpacesAndLineBreaksDiffer() {
        String original = "Built REST services for the payments team, cutting response time by 40%.";

        CvEdits.Span span = CvEdits.locate(CV, original);

        assertThat(span).isNotNull();
        assertThat(CV.substring(span.start(), span.end()))
                .isEqualTo("Built REST services for the\n  payments team, cutting  response time by 40%.");
    }

    @Test
    void curlyQuotesAndDashesCountAsPlainOnes() {
        CvEdits.Span span = CvEdits.locate(CV, "Led the \"billing\" migration - on time.");

        assertThat(span).isNotNull();
        assertThat(CV.substring(span.start(), span.end())).isEqualTo("Led the “billing” migration – on time.");
    }

    @Test
    void textThatIsNotInTheCvIsNotFound() {
        assertThat(CvEdits.locate(CV, "Built Kubernetes clusters.")).isNull();
        assertThat(CvEdits.locate(CV, "   ")).isNull();
        // case still matters: the edit must point at the CV's own words
        assertThat(CvEdits.locate(CV, "built rest services")).isNull();
    }

    @Test
    void editsAreAppliedInPlaceAndNothingElseChanges() {
        CvEdits.Span first = CvEdits.locate(CV, "Built REST services for the payments team,");
        CvEdits.Span second = CvEdits.locate(CV, "on time.");
        List<CvTailorResponse.CvEdit> edits = List.of(
                new CvTailorResponse.CvEdit("e1", "Experience", "x", "Designed REST APIs for the payments team,",
                        "r", first.start(), first.end()),
                new CvTailorResponse.CvEdit("e2", "Experience", "x", "on schedule.", "r", second.start(),
                        second.end()));

        assertThat(CvEdits.apply(CV, edits)).isEqualTo("""
                ## Experience

                - Designed REST APIs for the payments team, cutting  response time by 40%.
                - Led the “billing” migration – on schedule.""");
        assertThat(CvEdits.sameText("a  b\nc", " a b c ")).isTrue();
    }
}
