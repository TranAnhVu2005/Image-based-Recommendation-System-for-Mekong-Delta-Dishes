package com.ctu.nckh.foodrecommendation.module.scan.service;

import com.ctu.nckh.foodrecommendation.module.scan.dto.ScanSessionDTO;

import java.util.Map;

/**
 * Interface điều phối luồng quét ảnh: gửi ảnh sang AI Service, khớp tên nguyên liệu với MySQL và lưu lịch sử phiên quét.
 */
public interface ScanService {
    ScanSessionDTO createScan(byte[] imageBytes, String filename, String userId, Map<String, Object> preferences);
    ScanSessionDTO getScanById(String scanId);
}
