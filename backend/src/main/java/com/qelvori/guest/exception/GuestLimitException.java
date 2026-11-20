package com.qelvori.guest.exception;

/** A guest limit was reached; [code] tells the app which one. Answered with 429. */
public class GuestLimitException extends RuntimeException {

    public static final String AI = "GUEST_AI_LIMIT_EXCEEDED";
    public static final String NEW_GUESTS = "GUEST_CREATION_LIMIT_EXCEEDED";

    private final String code;

    public GuestLimitException(String code, String message) {
        super(message);
        this.code = code;
    }

    public String getCode() {
        return code;
    }
}
