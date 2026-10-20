package com.qelvori.tag.service;

import com.qelvori.common.exception.DuplicateNameException;
import com.qelvori.tag.dto.TagRequest;
import com.qelvori.tag.dto.TagResponse;
import com.qelvori.tag.entity.Tag;
import com.qelvori.tag.exception.TagNotFoundException;
import com.qelvori.tag.repository.TagRepository;
import java.util.Collection;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class TagService {

    private final TagRepository tagRepository;

    public TagService(TagRepository tagRepository) {
        this.tagRepository = tagRepository;
    }

    public List<TagResponse> list(UUID userId) {
        return tagRepository.findAllByUserIdOrderByNameAsc(userId).stream().map(TagResponse::from).toList();
    }

    @Transactional
    public TagResponse create(UUID userId, TagRequest request) {
        String name = request.name().strip();
        requireUniqueName(userId, name, null);
        return TagResponse.from(tagRepository.saveAndFlush(new Tag(userId, name)));
    }

    @Transactional
    public TagResponse rename(UUID userId, UUID id, TagRequest request) {
        Tag tag = findTag(userId, id);
        String name = request.name().strip();
        requireUniqueName(userId, name, id);
        tag.rename(name);
        return TagResponse.from(tagRepository.saveAndFlush(tag));
    }

    /** The tag is removed from all notes; the notes themselves are kept. */
    @Transactional
    public void delete(UUID userId, UUID id) {
        tagRepository.delete(findTag(userId, id));
    }

    /** Loads the user's tags with the given ids, failing if any of them is unknown or belongs to someone else. */
    public Set<Tag> findOwned(UUID userId, Collection<UUID> ids) {
        Set<UUID> wanted = new HashSet<>(ids);
        Set<Tag> found = new HashSet<>(tagRepository.findAllByUserIdAndIdIn(userId, wanted));
        if (found.size() != wanted.size()) {
            Set<UUID> foundIds = found.stream().map(Tag::getId).collect(Collectors.toSet());
            UUID missing = wanted.stream().filter(id -> !foundIds.contains(id)).findFirst().orElseThrow();
            throw new TagNotFoundException(missing);
        }
        return found;
    }

    private Tag findTag(UUID userId, UUID id) {
        return tagRepository.findByIdAndUserId(id, userId).orElseThrow(() -> new TagNotFoundException(id));
    }

    private void requireUniqueName(UUID userId, String name, UUID excludeId) {
        if (tagRepository.existsByName(userId, name, excludeId)) {
            throw new DuplicateNameException("A tag with this name already exists.");
        }
    }
}
