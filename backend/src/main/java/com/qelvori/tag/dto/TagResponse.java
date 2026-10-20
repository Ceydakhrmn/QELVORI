package com.qelvori.tag.dto;

import com.qelvori.tag.entity.Tag;
import java.util.UUID;

public record TagResponse(UUID id, String name) {

    public static TagResponse from(Tag tag) {
        return new TagResponse(tag.getId(), tag.getName());
    }
}
