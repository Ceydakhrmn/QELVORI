package com.qelvori.ghost.exception;

import java.util.UUID;

/** No open ghost note with this id for the user (dismissed and filled ones cannot be used again). */
public class GhostNotFoundException extends RuntimeException {

    public GhostNotFoundException(UUID id) {
        super("Ghost note not found: " + id);
    }
}
