package com.ctu.nckh.foodrecommendation.module.scan.service;

import com.ctu.nckh.foodrecommendation.module.scan.dto.ScanSessionDTO;

import java.util.Map;

public interface ScanService {
    ScanSessionDTO createScan(byte[] imageBytes, String filename, String userId, Map<String, Object> preferences);
    ScanSessionDTO getScanById(String scanId);
}
