package com.qelvori.common.exception;

public class InvalidSortPropertyException extends RuntimeException {

    private final String property;

    public InvalidSortPropertyException(String property) {
        super("Unknown sort property: " + property);
        this.property = property;
    }

    public String getProperty() {
        return property;
    }
}
