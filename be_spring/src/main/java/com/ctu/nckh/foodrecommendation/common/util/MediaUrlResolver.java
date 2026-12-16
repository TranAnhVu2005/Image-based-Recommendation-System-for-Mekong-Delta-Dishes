package com.ctu.nckh.foodrecommendation.common.util;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.Locale;
import java.util.Set;

/**
 * Port 1-1 từ be_nckh/app/utils/media_url.py:
 * Ưu tiên: (1) URL tuyệt đối hợp lệ -> (2) File tồn tại trong static/ -> (3) Placeholder Picsum ổn định theo SHA1.
 */
public final class MediaUrlResolver {

    public static final String DEFAULT_IMAGE_URL =
            "https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=1200";

    private static final Set<String> IMAGE_EXTENSIONS = Set.of(
            ".jpg", ".jpeg", ".png", ".webp", ".gif", ".bmp", ".avif"
    );

    private MediaUrlResolver() {}

    public static String resolveImageUrl(String rawUrl, String name, String publicBaseUrl, Path staticRoot) {
        String raw = rawUrl == null ? "" : rawUrl.trim();
        String base = (publicBaseUrl == null || publicBaseUrl.isBlank())
                ? "http://127.0.0.1:5000"
                : publicBaseUrl.replaceAll("/+$", "");

        if (isAbsoluteImageUrl(raw)) {
            return raw;
        }

        if (!raw.isEmpty()) {
            String normalized = raw.replace('\\', '/').replaceAll("^/+", "");
            if (normalized.startsWith("static/")) {
                normalized = normalized.substring("static/".length());
            }

            if (staticRoot != null) {
                Path candidate = staticRoot.resolve(normalized).normalize();
                if (candidate.startsWith(staticRoot.normalize()) && Files.isRegularFile(candidate)) {
                    return base + "/static/" + normalized;
                }
            }

            if (normalized.startsWith("images/")) {
                String fallbackLabel = (name != null && !name.isBlank())
                        ? name
                        : normalized.substring(normalized.lastIndexOf('/') + 1);
                return placeholderUrl(fallbackLabel);
            }
        }

        if (name != null && !name.isBlank()) {
            return placeholderUrl(name);
        }

        return DEFAULT_IMAGE_URL;
    }

    private static boolean isAbsoluteImageUrl(String url) {
        if (url == null || url.isEmpty()) {
            return false;
        }
        String lowered = url.toLowerCase(Locale.ROOT);
        if (!lowered.startsWith("http://") && !lowered.startsWith("https://")) {
            return false;
        }
        if (lowered.contains("source.unsplash.com")) {
            return false;
        }
        if (lowered.contains("images.unsplash.com")
                || lowered.contains("picsum.photos")
                || lowered.contains("dummyimage.com")) {
            return true;
        }
        String path = lowered.split("\\?", 2)[0];
        return IMAGE_EXTENSIONS.stream().anyMatch(path::endsWith);
    }

    private static String placeholderUrl(String label) {
        String text = (label == null || label.isBlank()) ? "Mon an" : label.trim();
        try {
            MessageDigest sha1 = MessageDigest.getInstance("SHA-1");
            byte[] digest = sha1.digest(text.getBytes(StandardCharsets.UTF_8));
            String seed = HexFormat.of().formatHex(digest).substring(0, 12);
            return "https://picsum.photos/seed/" + seed + "/1200/800";
        } catch (NoSuchAlgorithmException e) {
            return DEFAULT_IMAGE_URL;
        }
    }
}
