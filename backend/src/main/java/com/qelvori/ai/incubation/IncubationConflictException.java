package com.qelvori.ai.incubation;

/** The note is already incubating, or the user has as many incubating notes as allowed. */
public class IncubationConflictException extends RuntimeException {

    public IncubationConflictException(String message) {
        super(message);
    }
}
