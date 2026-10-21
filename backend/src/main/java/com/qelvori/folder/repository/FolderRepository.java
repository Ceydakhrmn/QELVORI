package com.qelvori.folder.repository;

import com.qelvori.folder.entity.Folder;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface FolderRepository extends JpaRepository<Folder, UUID> {

    List<Folder> findAllByUserIdOrderByNameAsc(UUID userId);

    Optional<Folder> findByIdAndUserId(UUID id, UUID userId);

    @Query("""
            select count(f) > 0 from Folder f
            where f.userId = :userId and lower(f.name) = lower(:name) and (:excludeId is null or f.id <> :excludeId)
            """)
    boolean existsByName(UUID userId, String name, UUID excludeId);
}
