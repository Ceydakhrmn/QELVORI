package com.qelvori.auth.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Component;

/**
 * Sends the reset code by email. Without SMTP settings (spring.mail.host), as in local development,
 * the code is written to the log instead.
 */
@Component
public class ResetCodeMailer {

    private static final Logger log = LoggerFactory.getLogger(ResetCodeMailer.class);

    private final ObjectProvider<JavaMailSender> mailSender;
    private final String from;

    public ResetCodeMailer(ObjectProvider<JavaMailSender> mailSender,
            @Value("${app.mail.from:QELVORI <no-reply@qelvori.app>}") String from) {
        this.mailSender = mailSender;
        this.from = from;
    }

    public void send(String email, String name, String code, long validMinutes) {
        JavaMailSender sender = mailSender.getIfAvailable();
        if (sender == null) {
            log.info("No SMTP configured. Password reset code for {}: {}", email, code);
            return;
        }
        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(from);
        message.setTo(email);
        message.setSubject("Your QELVORI password reset code: " + code);
        message.setText("""
                Hi %s,

                Your code to reset your QELVORI password is:

                    %s

                It works for %d minutes. If you did not ask for it, you can ignore this email; \
                your password stays the same.
                """.formatted(name, code, validMinutes));
        try {
            sender.send(message);
        } catch (MailException e) {
            // the request still succeeds; the user can ask for a new code
            log.warn("Could not send the password reset email to {}", email, e);
        }
    }
}
