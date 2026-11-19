package com.qelvori.auth.exception;

/**
 * The current password given to change it is wrong. A 400, not a 401: the session itself is valid,
 * and a 401 would make the app sign the user out.
 */
public class WrongPasswordException extends RuntimeException {

    public WrongPasswordException() {
        super("Current password is incorrect.");
    }
}
