package com.ctu.nckh.foodrecommendation.config;

import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * Phục vụ tệp ảnh tĩnh tại /static/** tương thích với MediaUrlResolver.
 */
@Configuration
@RequiredArgsConstructor
public class WebMvcConfig implements WebMvcConfigurer {

    private final MediaProperties mediaProperties;

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        String location = mediaProperties.getStaticRootPath().toUri().toString();
        registry.addResourceHandler("/static/**")
                .addResourceLocations(location);
    }
}
