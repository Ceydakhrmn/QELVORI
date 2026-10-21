package com.qelvori.tag.repository;

import com.qelvori.tag.entity.Tag;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface TagRepository extends JpaRepository<Tag, UUID> {

    List<Tag> findAllByUserIdOrderByNameAsc(UUID userId);

    Optional<Tag> findByIdAndUserId(UUID id, UUID userId);

    List<Tag> findAllByUserIdAndIdIn(UUID userId, Collection<UUID> ids);

    @Query("""
            select count(t) > 0 from Tag t
            where t.userId = :userId and lower(t.name) = lower(:name) and (:excludeId is null or t.id <> :excludeId)
            """)
    boolean existsByName(UUID userId, String name, UUID excludeId);
}
