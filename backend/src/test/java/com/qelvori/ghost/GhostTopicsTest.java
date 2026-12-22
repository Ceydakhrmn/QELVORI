package com.qelvori.ghost;

import static org.assertj.core.api.Assertions.assertThat;

import com.qelvori.ghost.service.GhostTopics;
import org.junit.jupiter.api.Test;

class GhostTopicsTest {

    private static boolean same(String a, String b) {
        return GhostTopics.sameTopic(GhostTopics.words(a), GhostTopics.words(b));
    }

    @Test
    void caseAccentsPunctuationAndSpacesDoNotMatter() {
        assertThat(same("Security", "  security! ")).isTrue();
        assertThat(same("SECURITY", "Security")).isTrue();
        assertThat(same("Güvenlik", "guvenlik")).isTrue();
        assertThat(same("İzinler", "izin")).isTrue();
        assertThat(same("Legal-permissions", "legal permissions")).isTrue();
        assertThat(GhostTopics.key("  Legal   PERMISSIONS. ")).isEqualTo(GhostTopics.key("legal permission"));
    }

    @Test
    void pluralAndIngEndingsWordOrderAndSmallWordsDoNotMatter() {
        assertThat(same("Tests", "Testing")).isTrue();
        assertThat(same("Policies", "policy")).isTrue();
        assertThat(same("Permission, legal", "Legal permissions")).isTrue();
        assertThat(same("The launch plan", "launch plan")).isTrue();
        assertThat(same("Hukuki izinler", "hukuki izin")).isTrue();
        assertThat(same("Test ve güvenlik", "güvenlik testleri")).isTrue();
    }

    @Test
    void aNarrowerFormIsTheSameTopicButDifferentTopicsAreNot() {
        assertThat(same("Security", "Security testing")).isTrue();
        assertThat(same("Security", "Testing")).isFalse();
        assertThat(same("Pricing", "Prices")).isFalse();
        assertThat(same("and", "the")).isFalse();
    }

    @Test
    void aNoteTitleCoversATopicWhenItHasAllOfItsWords() {
        assertThat(GhostTopics.coveredBy(GhostTopics.words("security"), "Security plan")).isTrue();
        assertThat(GhostTopics.coveredBy(GhostTopics.words("Güvenlik"), "GUVENLIK")).isTrue();
        assertThat(GhostTopics.coveredBy(GhostTopics.words("Security testing"), "Security")).isFalse();
        assertThat(GhostTopics.coveredBy(GhostTopics.words("the"), "The plan")).isFalse();
    }
}
