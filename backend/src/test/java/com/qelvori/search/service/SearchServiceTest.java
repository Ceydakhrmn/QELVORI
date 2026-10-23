package com.qelvori.search.service;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class SearchServiceTest {

    @Test
    void turnsWordsIntoPrefixQuery() {
        assertThat(SearchService.toTsQuery("redis cache")).isEqualTo("redis:* & cache:*");
        assertThat(SearchService.toTsQuery("  Şifre,   güvenliği! ")).isEqualTo("Şifre:* & güvenliği:*");
    }

    @Test
    void dropsTsQuerySyntax() {
        assertThat(SearchService.toTsQuery("a & b | !c (d) 'e' :*")).isEqualTo("a:* & b:* & c:* & d:* & e:*");
        assertThat(SearchService.toTsQuery("!!! ???")).isEmpty();
        assertThat(SearchService.toTsQuery(null)).isEmpty();
    }

    @Test
    void limitsTheNumberOfWords() {
        assertThat(SearchService.toTsQuery("a b c d e f g h i j k l").split(" & ")).hasSize(10);
    }
}
