package com.qelvori.premium.service;

import com.qelvori.premium.dto.PremiumStatusResponse;
import com.qelvori.premium.entity.PremiumInterest;
import com.qelvori.premium.repository.PremiumInterestRepository;
import java.time.Clock;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * The Premium waiting list. Nothing is sold yet: the list only shows how many people want Premium and
 * which screen brought them (the profile or the daily AI limit).
 */
@Service
public class PremiumService {

    private final PremiumInterestRepository repository;
    private final Clock clock;

    public PremiumService(PremiumInterestRepository repository, Clock clock) {
        this.repository = repository;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public PremiumStatusResponse status(UUID userId) {
        return new PremiumStatusResponse(repository.existsById(userId));
    }

    /** Joins the list; asking again keeps the first time and the first source. */
    @Transactional
    public PremiumStatusResponse join(UUID userId, String source) {
        if (!repository.existsById(userId)) {
            repository.save(new PremiumInterest(userId, source, clock.instant()));
        }
        return new PremiumStatusResponse(true);
    }

    @Transactional
    public void leave(UUID userId) {
        repository.deleteById(userId);
    }
}
