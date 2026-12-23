package com.ctu.nckh.foodrecommendation.repository;

import com.ctu.nckh.foodrecommendation.entity.ScanSession;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * JPA Repository thao tác bảng `scan_sessions` (lưu lịch sử các phiên quét ảnh AI).
 */
public interface ScanSessionRepository extends JpaRepository<ScanSession, String> {
}
