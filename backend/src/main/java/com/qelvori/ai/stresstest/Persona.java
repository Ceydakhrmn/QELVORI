package com.qelvori.ai.stresstest;

import java.util.Locale;

/** Who critiques the note in a Stress Test, and what they look for. */
enum Persona {
    TOUGH_INVESTOR("a tough investor deciding whether to put money in",
            "budget, revenue, costs, market size, competition and whether the numbers add up"),
    PICKY_CUSTOMER("a picky customer deciding whether to pay for and keep using this",
            "the real benefit, price, ease of use, trust and what would make them leave"),
    SENIOR_ARCHITECT("a senior software architect reviewing the plan before it is built",
            "scale, security, reliability, running costs, hidden complexity and technical risk");

    static final String PATTERN = "tough_investor|picky_customer|senior_architect";

    static final String MESSAGE = "must be tough_investor, picky_customer or senior_architect";

    private final String who;
    private final String focus;

    Persona(String who, String focus) {
        this.who = who;
        this.focus = focus;
    }

    String who() {
        return who;
    }

    String focus() {
        return focus;
    }

    String value() {
        return name().toLowerCase(Locale.ROOT);
    }

    static Persona of(String value) {
        return valueOf(value.strip().toUpperCase(Locale.ROOT));
    }
}
