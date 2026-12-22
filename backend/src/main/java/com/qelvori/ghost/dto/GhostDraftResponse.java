package com.qelvori.ghost.dto;

/** A guest's draft note, saved on the device: the title and the Markdown text. */
public record GhostDraftResponse(String title, String content, String provider, String model) {
}
