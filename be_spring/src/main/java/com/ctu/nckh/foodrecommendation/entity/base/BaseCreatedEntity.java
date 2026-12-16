package com.ctu.nckh.foodrecommendation.entity.base;

import jakarta.persistence.Column;
import jakarta.persistence.MappedSuperclass;
import jakarta.persistence.PrePersist;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * Lớp thực thể nền bổ sung created_at.
 */
@Getter
@Setter
@MappedSuperclass
public abstract class BaseCreatedEntity extends BaseEntity {

    @Column(name = "created_at")
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreateTimestamp() {
        if (this.createdAt == null) {
            this.createdAt = LocalDateTime.now();
        }
    }
}
