package com.qelvori.ai.provider;

public interface AiProvider {

    String name();

    AiCompletion complete(AiPrompt prompt);
}
