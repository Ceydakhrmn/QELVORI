package com.qelvori.note.service;

import com.qelvori.note.repository.NoteRepository;
import java.time.Clock;
import java.time.Duration;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Permanently deletes notes that have been in the trash longer than the retention period. */
@Service
public class TrashPurgeService {

    private static final Logger log = LoggerFactory.getLogger(TrashPurgeService.class);

    private final NoteRepository noteRepository;
    private final Clock clock;
    private final Duration retention;

    public TrashPurgeService(NoteRepository noteRepository, Clock clock,
            @Value("${app.notes.trash-retention}") Duration retention) {
        this.noteRepository = noteRepository;
        this.clock = clock;
        this.retention = retention;
    }

    @Scheduled(cron = "${app.notes.trash-purge-cron}")
    @Transactional
    public int purgeExpired() {
        int deleted = noteRepository.deleteTrashedBefore(clock.instant().minus(retention));
        if (deleted > 0) {
            log.info("Purged {} notes from the trash", deleted);
        }
        return deleted;
    }
}
