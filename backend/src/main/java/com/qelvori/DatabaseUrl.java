package com.qelvori;

import java.net.URI;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Hosting services such as Neon hand out the database address as a single
 * {@code postgresql://user:password@host/database?sslmode=require} string. Spring needs a JDBC URL with the
 * user and password as separate settings, so this turns one into the other.
 */
final class DatabaseUrl {

    private DatabaseUrl() {
    }

    /**
     * Returns the {@code spring.datasource.*} settings for a {@code postgres://} or {@code postgresql://} address,
     * or an empty map for anything else (such as a JDBC URL, which is used as it is).
     */
    static Map<String, String> toDataSourceProperties(String url) {
        if (url == null || !(url.startsWith("postgres://") || url.startsWith("postgresql://"))) {
            return Map.of();
        }
        URI uri = URI.create(url);
        StringBuilder jdbcUrl = new StringBuilder("jdbc:postgresql://").append(uri.getHost());
        if (uri.getPort() != -1) {
            jdbcUrl.append(':').append(uri.getPort());
        }
        jdbcUrl.append(uri.getRawPath());
        String sslMode = sslMode(uri.getRawQuery());
        if (sslMode != null) {
            jdbcUrl.append("?sslmode=").append(sslMode);
        }

        Map<String, String> properties = new LinkedHashMap<>();
        properties.put("spring.datasource.url", jdbcUrl.toString());
        String userInfo = uri.getRawUserInfo();
        if (userInfo != null) {
            int colon = userInfo.indexOf(':');
            properties.put("spring.datasource.username", decode(colon < 0 ? userInfo : userInfo.substring(0, colon)));
            if (colon >= 0) {
                properties.put("spring.datasource.password", decode(userInfo.substring(colon + 1)));
            }
        }
        return properties;
    }

    /** Only {@code sslmode} is kept: other libpq options (like {@code channel_binding}) mean nothing to JDBC. */
    private static String sslMode(String query) {
        if (query == null) {
            return null;
        }
        for (String pair : query.split("&")) {
            if (pair.startsWith("sslmode=")) {
                return pair.substring("sslmode=".length());
            }
        }
        return null;
    }

    private static String decode(String value) {
        return URLDecoder.decode(value, StandardCharsets.UTF_8);
    }
}
