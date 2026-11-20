package com.qelvori.guest.exception;

/** The 7-day guest period is over (or the guest is unknown). Answered with 403. */
public class GuestExpiredException extends RuntimeException {

    public static final String CODE = "GUEST_EXPIRED";

    public GuestExpiredException() {
        super("Your 7-day guest period has ended. Sign in or create a free account to continue.");
    }
}
