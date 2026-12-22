package com.qelvori.ghost.dto;

import java.time.Instant;
import java.util.List;

/**
 * The folder's open ghost notes. {@code scannedAt} is null when the folder was never scanned;
 * {@code changedSinceScan} says its notes were added, edited, moved or deleted since the last scan.
 */
public record GhostListResponse(List<GhostResponse> ghosts, Instant scannedAt, boolean changedSinceScan) {
}
