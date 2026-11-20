package com.qelvori.guest.controller;

import com.qelvori.guest.dto.GuestResponse;
import com.qelvori.guest.service.GuestService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
public class GuestController {

    private final GuestService guestService;

    public GuestController(GuestService guestService) {
        this.guestService = guestService;
    }

    @Operation(summary = "Start a 7-day guest session",
            description = "Returns a token that works only for the AI endpoints, with "
                    + GuestService.DAILY_AI_LIMIT + " requests a day. The guest's notes stay on the device. "
                    + "At most " + GuestService.NEW_GUESTS_PER_IP_PER_DAY + " new guests per network a day.")
    @PostMapping("/guest")
    public ResponseEntity<GuestResponse> start(HttpServletRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(guestService.start(request.getRemoteAddr()));
    }
}
