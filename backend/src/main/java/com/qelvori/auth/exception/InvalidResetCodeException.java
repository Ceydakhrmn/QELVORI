package com.qelvori.auth.exception;

/**
 * The reset code is wrong, expired, already used or out of attempts, or the email is unknown.
 * All cases share one message, so the response does not reveal which emails have an account.
 */
public class InvalidResetCodeException extends RuntimeException {

    public InvalidResetCodeException() {
        super("The code is invalid or has expired.");
    }
}
