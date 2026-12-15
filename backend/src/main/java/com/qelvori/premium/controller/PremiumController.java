package com.qelvori.premium.controller;

import com.qelvori.premium.dto.PremiumInterestRequest;
import com.qelvori.premium.dto.PremiumStatusResponse;
import com.qelvori.premium.service.PremiumService;
import com.qelvori.security.CurrentUserId;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/premium")
public class PremiumController {

    private final PremiumService premiumService;

    public PremiumController(PremiumService premiumService) {
        this.premiumService = premiumService;
    }

    @Operation(summary = "Whether the user is on the Premium waiting list")
    @GetMapping
    public PremiumStatusResponse status(@CurrentUserId UUID userId) {
        return premiumService.status(userId);
    }

    @Operation(summary = "Join the Premium waiting list",
            description = "Optional body {\"source\": \"profile\" | \"daily_limit\"}. Joining again changes nothing.")
    @PostMapping("/interest")
    public PremiumStatusResponse join(
            @CurrentUserId UUID userId, @Valid @RequestBody(required = false) PremiumInterestRequest request) {
        return premiumService.join(userId, request == null ? null : request.source());
    }

    @Operation(summary = "Leave the Premium waiting list")
    @DeleteMapping("/interest")
    public ResponseEntity<Void> leave(@CurrentUserId UUID userId) {
        premiumService.leave(userId);
        return ResponseEntity.noContent().build();
    }
}
