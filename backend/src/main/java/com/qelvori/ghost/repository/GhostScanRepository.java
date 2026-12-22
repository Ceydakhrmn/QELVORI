package com.qelvori.ghost.repository;

import com.qelvori.ghost.entity.GhostScan;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface GhostScanRepository extends JpaRepository<GhostScan, UUID> {

    Optional<GhostScan> findByFolderIdAndUserId(UUID folderId, UUID userId);
}
