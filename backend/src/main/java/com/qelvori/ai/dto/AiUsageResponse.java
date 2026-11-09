package com.qelvori.ai.dto;

public record AiUsageResponse(boolean available, int usedToday, int dailyLimit, int remainingToday) {
}
