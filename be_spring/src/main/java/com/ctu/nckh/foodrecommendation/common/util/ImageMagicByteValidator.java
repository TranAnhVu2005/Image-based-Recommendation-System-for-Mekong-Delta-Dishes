package com.ctu.nckh.foodrecommendation.common.util;

import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;

/**
 * Kiểm tra magic bytes thực tế của file ảnh upload tại /api/scan (chống giả mạo đuôi file).
 */
public final class ImageMagicByteValidator {

    private static final int MAX_FILENAME_LENGTH = 255;

    private ImageMagicByteValidator() {}

    public static String validateAndDetectMimeType(byte[] bytes, String originalFilename) {
        if (bytes == null || bytes.length == 0) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Image file is empty");
        }

        if (isJpeg(bytes)) {
            return "image/jpeg";
        }
        if (isPng(bytes)) {
            return "image/png";
        }
        if (isWebp(bytes)) {
            return "image/webp";
        }
        if (isGif(bytes)) {
            return "image/gif";
        }

        throw new AppException(ErrorCode.BAD_REQUEST, "Unsupported or invalid image format (only JPEG, PNG, WEBP, GIF allowed)");
    }

    public static String sanitizeFilename(String originalFilename) {
        if (originalFilename == null || originalFilename.isBlank()) {
            return "upload.jpg";
        }
        String base = originalFilename.replace('\\', '/');
        int idx = base.lastIndexOf('/');
        if (idx >= 0) {
            base = base.substring(idx + 1);
        }
        String cleaned = base.replaceAll("[\\p{Cntrl}]", "").trim();
        if (cleaned.isEmpty()) {
            return "upload.jpg";
        }
        return cleaned.length() > MAX_FILENAME_LENGTH ? cleaned.substring(0, MAX_FILENAME_LENGTH) : cleaned;
    }

    private static boolean isJpeg(byte[] b) {
        return b.length >= 3
                && (b[0] & 0xFF) == 0xFF
                && (b[1] & 0xFF) == 0xD8
                && (b[2] & 0xFF) == 0xFF;
    }

    private static boolean isPng(byte[] b) {
        return b.length >= 8
                && (b[0] & 0xFF) == 0x89
                && b[1] == 'P'
                && b[2] == 'N'
                && b[3] == 'G';
    }

    private static boolean isWebp(byte[] b) {
        return b.length >= 12
                && b[0] == 'R' && b[1] == 'I' && b[2] == 'F' && b[3] == 'F'
                && b[8] == 'W' && b[9] == 'E' && b[10] == 'B' && b[11] == 'P';
    }

    private static boolean isGif(byte[] b) {
        return b.length >= 6
                && b[0] == 'G' && b[1] == 'I' && b[2] == 'F' && b[3] == '8';
    }
}
