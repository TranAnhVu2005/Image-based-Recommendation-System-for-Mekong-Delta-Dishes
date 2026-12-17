package com.ctu.nckh.foodrecommendation.common.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Thông tin phân trang theo chuẩn snake_case của Flask API.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class PaginationMeta {
    private long total;
    private int page;
    private int perPage;
    private int totalPages;
}
