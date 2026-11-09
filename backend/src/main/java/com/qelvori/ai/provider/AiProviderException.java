package com.qelvori.ai.provider;

/** A single provider failed; the next provider in the chain may still succeed. */
public class AiProviderException extends RuntimeException {

    public AiProviderException(String message) {
        super(message);
    }

    public AiProviderException(String message, Throwable cause) {
        super(message, cause);
    }
}
