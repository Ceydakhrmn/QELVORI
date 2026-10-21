package com.qelvori.common.exception;

/** A folder or tag with the same name already exists for this user. */
public class DuplicateNameException extends RuntimeException {

    public DuplicateNameException(String message) {
        super(message);
    }
}
