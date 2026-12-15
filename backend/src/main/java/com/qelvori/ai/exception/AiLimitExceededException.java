package com.qelvori.ai.exception;

public class AiLimitExceededException extends RuntimeException {

    /** The limit that was reached, sent to the app as the problem's {@code limit} property. */
    public enum Limit {
        DAILY("daily"), PER_MINUTE("per_minute");

        private final String value;

        Limit(String value) {
            this.value = value;
        }

        public String value() {
            return value;
        }
    }

    private final Limit limit;

    public AiLimitExceededException(String message, Limit limit) {
        super(message);
        this.limit = limit;
    }

    public Limit limit() {
        return limit;
    }
}
