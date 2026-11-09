package com.qelvori.ai.config;

import com.qelvori.ai.provider.AiClient;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
@EnableConfigurationProperties(AiProperties.class)
public class AiConfig {

    @Bean
    public AiClient aiClient(AiProperties properties) {
        return AiClient.fromProperties(properties);
    }
}
