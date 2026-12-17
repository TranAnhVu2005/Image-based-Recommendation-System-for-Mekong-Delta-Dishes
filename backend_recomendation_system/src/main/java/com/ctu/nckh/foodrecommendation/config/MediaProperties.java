package com.ctu.nckh.foodrecommendation.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

import java.nio.file.Path;
import java.nio.file.Paths;

/**
 * Cấu hình đường dẫn public URL và thư mục static phục vụ ảnh tĩnh.
 */
@Data
@Component
@ConfigurationProperties(prefix = "app.media")
public class MediaProperties {
    private String publicUrl = "http://127.0.0.1:5000";
    private String staticDir = "static";

    public Path getStaticRootPath() {
        return Paths.get(staticDir).toAbsolutePath().normalize();
    }
}
