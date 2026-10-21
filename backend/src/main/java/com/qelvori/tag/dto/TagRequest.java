package com.qelvori.tag.dto;

import com.qelvori.tag.entity.Tag;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record TagRequest(
        @NotBlank(message = "Name must not be blank")
        @Size(max = Tag.NAME_MAX_LENGTH, message = "Name must be at most {max} characters")
        String name) {
}
