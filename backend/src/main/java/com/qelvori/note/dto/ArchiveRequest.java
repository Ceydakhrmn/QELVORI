package com.qelvori.note.dto;

import jakarta.validation.constraints.NotNull;

public record ArchiveRequest(@NotNull(message = "archived must be true or false") Boolean archived) {
}
