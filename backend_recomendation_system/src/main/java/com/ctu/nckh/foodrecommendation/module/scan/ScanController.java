package com.ctu.nckh.foodrecommendation.module.scan;

import com.ctu.nckh.foodrecommendation.common.dto.ApiResponse;
import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.module.scan.dto.ScanSessionDTO;
import com.ctu.nckh.foodrecommendation.module.scan.service.ScanService;
import com.ctu.nckh.foodrecommendation.security.UserIdResolver;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Controller REST tiếp nhận ảnh chụp nguyên liệu (multipart/form-data), điều phối nhận diện qua AI Service,
 * đối chiếu bảng {@code ingredients} và lưu lịch sử phiên quét vào {@code scan_sessions}.
 */
@RestController
@RequestMapping("/api/scan")
@RequiredArgsConstructor
@Tag(name = "Scan", description = "Ingredient scan endpoints")
public class ScanController {

    private final ScanService scanService;
    private final UserIdResolver userIdResolver;

    @PostMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<ApiResponse<ScanSessionDTO>> createScan(
            HttpServletRequest httpRequest,
            @RequestParam(value = "image", required = false) MultipartFile imageFile,
            @RequestParam(value = "difficulty", required = false) String difficulty,
            @RequestParam(value = "cook_time_max", required = false) String cookTimeMax,
            @RequestParam(value = "cuisine_type", required = false) String cuisineType,
            @RequestParam(value = "diet_tags", required = false) String dietTags
    ) throws IOException {
        if (imageFile == null) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Missing image file");
        }
        byte[] bytes = imageFile.getBytes();
        if (bytes.length == 0) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Image file is empty");
        }

        Map<String, Object> preferences = parsePreferences(difficulty, cookTimeMax, cuisineType, dietTags);
        ScanSessionDTO session = scanService.createScan(
                bytes,
                imageFile.getOriginalFilename(),
                userIdResolver.resolve(httpRequest),
                preferences
        );

        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(session, "Scan completed with recipe suggestions"));
    }

    @GetMapping("/{scanId}")
    public ResponseEntity<ApiResponse<ScanSessionDTO>> getScan(@PathVariable String scanId) {
        return ResponseEntity.ok(ApiResponse.ok(
                scanService.getScanById(scanId),
                "Scan session retrieved successfully"
        ));
    }

    private Map<String, Object> parsePreferences(String difficulty, String cookTimeMax, String cuisineType, String dietTags) {
        Map<String, Object> prefs = new LinkedHashMap<>();
        if (difficulty != null && !difficulty.isBlank()) {
            prefs.put("difficulty", difficulty.trim());
        }
        if (cookTimeMax != null && !cookTimeMax.isBlank()) {
            try {
                prefs.put("cook_time_max", Integer.parseInt(cookTimeMax.trim()));
            } catch (NumberFormatException ignored) {
            }
        }
        if (cuisineType != null && !cuisineType.isBlank()) {
            prefs.put("cuisine_type", cuisineType.trim());
        }
        if (dietTags != null && !dietTags.isBlank()) {
            List<String> tags = Arrays.stream(dietTags.split(","))
                    .map(String::trim)
                    .filter(s -> !s.isEmpty())
                    .toList();
            if (!tags.isEmpty()) {
                prefs.put("diet_tags", tags);
            }
        }
        return prefs.isEmpty() ? null : prefs;
    }
}
