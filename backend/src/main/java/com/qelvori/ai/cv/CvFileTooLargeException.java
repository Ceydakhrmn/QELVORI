package com.qelvori.ai.cv;

/** An uploaded job posting picture or CV file is larger than allowed (413). */
public class CvFileTooLargeException extends RuntimeException {

    public CvFileTooLargeException(String message) {
        super(message);
    }
}
