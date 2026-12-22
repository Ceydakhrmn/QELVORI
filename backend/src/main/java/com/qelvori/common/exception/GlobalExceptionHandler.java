package com.qelvori.common.exception;

import com.qelvori.ai.cv.CvFileTooLargeException;
import com.qelvori.ai.incubation.IncubationConflictException;
import com.qelvori.ai.exception.AiLimitExceededException;
import com.qelvori.ai.exception.AiUnavailableException;
import com.qelvori.ai.exception.InvalidAiRequestException;
import com.qelvori.auth.exception.EmailAlreadyUsedException;
import com.qelvori.auth.exception.InvalidCredentialsException;
import com.qelvori.auth.exception.InvalidRefreshTokenException;
import com.qelvori.auth.exception.InvalidResetCodeException;
import com.qelvori.auth.exception.WrongPasswordException;
import com.qelvori.folder.exception.FolderNotFoundException;
import com.qelvori.ghost.exception.GhostNotFoundException;
import com.qelvori.guest.exception.GuestExpiredException;
import com.qelvori.guest.exception.GuestLimitException;
import com.qelvori.note.exception.NoteNotFoundException;
import com.qelvori.tag.exception.TagNotFoundException;
import com.qelvori.user.exception.UserNotFoundException;
import java.util.LinkedHashMap;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.TypeMismatchException;
import org.springframework.data.core.PropertyReferenceException;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.context.request.WebRequest;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.servlet.mvc.method.annotation.ResponseEntityExceptionHandler;

/**
 * Central error handling. Every error is returned as an RFC 9457 {@link ProblemDetail}
 * without stack traces or internal details.
 */
@RestControllerAdvice
public class GlobalExceptionHandler extends ResponseEntityExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    @ExceptionHandler({NoteNotFoundException.class, UserNotFoundException.class, FolderNotFoundException.class,
            TagNotFoundException.class, GhostNotFoundException.class})
    public ProblemDetail handleNotFound(RuntimeException ex) {
        return problem(HttpStatus.NOT_FOUND, "Resource not found", ex.getMessage());
    }

    @ExceptionHandler({EmailAlreadyUsedException.class, DuplicateNameException.class, IncubationConflictException.class})
    public ProblemDetail handleConflict(RuntimeException ex) {
        return problem(HttpStatus.CONFLICT, "Conflict", ex.getMessage());
    }

    @ExceptionHandler({InvalidCredentialsException.class, InvalidRefreshTokenException.class})
    public ProblemDetail handleAuthenticationFailure(RuntimeException ex) {
        return problem(HttpStatus.UNAUTHORIZED, "Unauthorized", ex.getMessage());
    }

    @ExceptionHandler(WrongPasswordException.class)
    public ProblemDetail handleWrongPassword(WrongPasswordException ex) {
        ProblemDetail body = problem(HttpStatus.BAD_REQUEST, "Validation failed", ex.getMessage());
        body.setProperty("errors", Map.of("currentPassword", ex.getMessage()));
        return body;
    }

    @ExceptionHandler(InvalidResetCodeException.class)
    public ProblemDetail handleInvalidResetCode(InvalidResetCodeException ex) {
        ProblemDetail body = problem(HttpStatus.BAD_REQUEST, "Validation failed", ex.getMessage());
        body.setProperty("errors", Map.of("code", ex.getMessage()));
        return body;
    }

    @ExceptionHandler(PropertyReferenceException.class)
    public ProblemDetail handleInvalidSortProperty(PropertyReferenceException ex) {
        return problem(HttpStatus.BAD_REQUEST, "Invalid request parameter",
                "Unknown sort property: " + ex.getPropertyName());
    }

    @ExceptionHandler(InvalidAiRequestException.class)
    public ProblemDetail handleInvalidAiRequest(InvalidAiRequestException ex) {
        return problem(HttpStatus.BAD_REQUEST, "Invalid AI request", ex.getMessage());
    }

    @ExceptionHandler(GuestLimitException.class)
    public ProblemDetail handleGuestLimit(GuestLimitException ex) {
        ProblemDetail body = problem(HttpStatus.TOO_MANY_REQUESTS, "Guest limit reached", ex.getMessage());
        body.setProperty("code", ex.getCode());
        return body;
    }

    @ExceptionHandler(GuestExpiredException.class)
    public ProblemDetail handleGuestExpired(GuestExpiredException ex) {
        ProblemDetail body = problem(HttpStatus.FORBIDDEN, "Guest period ended", ex.getMessage());
        body.setProperty("code", GuestExpiredException.CODE);
        return body;
    }

    @ExceptionHandler(AiLimitExceededException.class)
    public ProblemDetail handleAiLimit(AiLimitExceededException ex) {
        ProblemDetail problem = problem(HttpStatus.TOO_MANY_REQUESTS, "AI limit reached", ex.getMessage());
        // "daily" or "per_minute": the app offers Premium only when the day's uses are spent
        problem.setProperty("limit", ex.limit().value());
        return problem;
    }

    @ExceptionHandler(AiUnavailableException.class)
    public ProblemDetail handleAiUnavailable(AiUnavailableException ex) {
        return problem(HttpStatus.SERVICE_UNAVAILABLE, "AI unavailable", ex.getMessage());
    }

    @ExceptionHandler(CvFileTooLargeException.class)
    public ProblemDetail handleFileTooLarge(CvFileTooLargeException ex) {
        return problem(HttpStatus.CONTENT_TOO_LARGE, "File too large", ex.getMessage());
    }

    @ExceptionHandler(InvalidSortPropertyException.class)
    public ProblemDetail handleInvalidSort(InvalidSortPropertyException ex) {
        return problem(HttpStatus.BAD_REQUEST, "Invalid request parameter", ex.getMessage());
    }

    @ExceptionHandler(Exception.class)
    public ProblemDetail handleUnexpected(Exception ex) {
        log.error("Unexpected error", ex);
        return problem(HttpStatus.INTERNAL_SERVER_ERROR, "Internal server error",
                "An unexpected error occurred.");
    }

    @Override
    protected ResponseEntity<Object> handleMethodArgumentNotValid(
            MethodArgumentNotValidException ex, HttpHeaders headers, HttpStatusCode status, WebRequest request) {
        Map<String, String> errors = new LinkedHashMap<>();
        for (FieldError error : ex.getBindingResult().getFieldErrors()) {
            errors.putIfAbsent(error.getField(), error.getDefaultMessage());
        }
        ProblemDetail body = problem(HttpStatus.BAD_REQUEST, "Validation failed",
                "One or more fields are invalid.");
        body.setProperty("errors", errors);
        return ResponseEntity.badRequest().body(body);
    }

    @Override
    protected ResponseEntity<Object> handleTypeMismatch(
            TypeMismatchException ex, HttpHeaders headers, HttpStatusCode status, WebRequest request) {
        String name = ex.getPropertyName() != null ? ex.getPropertyName() : "parameter";
        ProblemDetail body = problem(HttpStatus.BAD_REQUEST, "Invalid request parameter",
                "Invalid value for '" + name + "': " + ex.getValue());
        return ResponseEntity.badRequest().body(body);
    }

    @Override
    protected ResponseEntity<Object> handleMaxUploadSizeExceededException(
            MaxUploadSizeExceededException ex, HttpHeaders headers, HttpStatusCode status, WebRequest request) {
        ProblemDetail body = problem(HttpStatus.CONTENT_TOO_LARGE, "File too large",
                "The file is too large. Pictures and CV files can be at most 5 MB.");
        return ResponseEntity.status(HttpStatus.CONTENT_TOO_LARGE).body(body);
    }

    private static ProblemDetail problem(HttpStatus status, String title, String detail) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
        problem.setTitle(title);
        return problem;
    }
}
