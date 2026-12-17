package com.ctu.nckh.foodrecommendation.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

import java.time.Duration;

/**
 * Cấu hình RestClient với connect/read timeout bảo vệ khỏi treo kết nối AI Service.
 */
@Configuration
public class RestClientConfig {

    @Bean
    @Primary
    public RestClient aiRestClient(AiServiceProperties properties) {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(10));
        factory.setReadTimeout(Duration.ofSeconds(Math.max(10, properties.getTimeoutSeconds())));
        return RestClient.builder()
                .requestFactory(factory)
                .build();
    }

    @Bean
    public RestClient aiHealthRestClient() {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(2));
        factory.setReadTimeout(Duration.ofSeconds(2));
        return RestClient.builder()
                .requestFactory(factory)
                .build();
    }
}
