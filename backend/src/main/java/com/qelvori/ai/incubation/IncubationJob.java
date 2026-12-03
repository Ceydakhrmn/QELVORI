package com.qelvori.ai.incubation;

import com.qelvori.ai.exception.AiLimitExceededException;
import com.qelvori.note.entity.Note;
import com.qelvori.note.repository.NoteRepository;
import java.time.Clock;
import java.time.Instant;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.domain.PageRequest;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Adds the incubation layers that are due, every hour while the server runs and shortly after it
 * starts. A note over its owner's AI limit, or one the AI could not write for, is tried again next time.
 */
@Component
public class IncubationJob {

    private static final Logger log = LoggerFactory.getLogger(IncubationJob.class);
    private static final int BATCH = 50;

    private final NoteRepository notes;
    private final IncubationService incubation;
    private final Clock clock;

    public IncubationJob(NoteRepository notes, IncubationService incubation, Clock clock) {
        this.notes = notes;
        this.incubation = incubation;
        this.clock = clock;
    }

    @Scheduled(fixedDelayString = "${app.incubation.check-every}", initialDelayString = "${app.incubation.first-check}")
    public void run() {
        runOnce();
    }

    /** Returns how many layers were added. */
    public int runOnce() {
        Instant now = clock.instant();
        int added = 0;
        for (Note note : notes.findDueForIncubation(now, incubation.editedBefore(now), PageRequest.of(0, BATCH))) {
            Integer before = note.getIncubationStage();
            try {
                Integer after = incubation.step(note.getUserId(), note.getId()).incubationStage();
                if (after != null && !after.equals(before)) {
                    added++;
                }
            } catch (AiLimitExceededException e) {
                log.debug("Incubation of note {} waits: the owner is over the AI limit", note.getId());
            } catch (RuntimeException e) {
                log.warn("Incubation of note {} failed, will retry: {}", note.getId(), e.getMessage());
            }
        }
        if (added > 0) {
            log.info("Added {} incubation layers", added);
        }
        return added;
    }
}
