package com.qelvori.ai.stresstest;

import java.util.List;

/**
 * One verdict per critique ({@code resolved}, {@code partly} or {@code open}, with a short note) and
 * the resilience score worked out from them on the server, never guessed by the model.
 */
public record StressJudgeResponse(List<Verdict> verdicts, int score, String provider, String model) {

    public record Verdict(String id, String verdict, String note) {
    }
}
