package com.qelvori.premium.repository;

import com.qelvori.premium.entity.PremiumInterest;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface PremiumInterestRepository extends JpaRepository<PremiumInterest, UUID> {
}
