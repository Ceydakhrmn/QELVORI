package com.qelvori.ai.provider;

/** A picture sent along with a prompt, for models that can read images (e.g. a job posting screenshot). */
public record AiImage(String mediaType, byte[] data) {

    /** The image as a data URL, the form OpenAI-compatible APIs accept. */
    public String dataUrl() {
        return "data:" + mediaType + ";base64," + java.util.Base64.getEncoder().encodeToString(data);
    }
}
