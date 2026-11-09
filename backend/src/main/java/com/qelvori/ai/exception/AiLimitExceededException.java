package com.qelvori.ai.exception;

public class AiLimitExceededException extends RuntimeException {

    public AiLimitExceededException(String message) {
        super(message);
    }
}
