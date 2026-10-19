package com.qelvori.note.dto;

import jakarta.validation.constraints.NotNull;

public record FavoriteRequest(@NotNull(message = "favorite must be true or false") Boolean favorite) {
}
