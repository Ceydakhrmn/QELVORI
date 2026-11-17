package com.qelvori.ai.dto;

/**
 * What the AI works on: the text the user selected, the whole note, the user's notes as a whole
 * ({@code MY_KNOWLEDGE}, the assistant) or nothing but the question ({@code GENERAL}).
 */
public enum AiScope {
    SELECTED_TEXT,
    CURRENT_NOTE,
    MY_KNOWLEDGE,
    GENERAL
}
