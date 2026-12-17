package com.ctu.nckh.foodrecommendation.common.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Khung phản hồi chuẩn cho danh sách có phân trang.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class PaginatedResponse<T> {
    private boolean success;
    private String message;
    private List<T> data;
    private PaginationMeta pagination;

    public static <T> PaginatedResponse<T> of(List<T> items, long total, int page, int perPage, String message) {
        int totalPages = (int) ((total + perPage - 1) / perPage);
        return new PaginatedResponse<>(
                true,
                message,
                items,
                new PaginationMeta(total, page, perPage, totalPages)
        );
    }
}
