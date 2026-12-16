package com.ctu.nckh.foodrecommendation.entity.base;

import jakarta.persistence.Column;
import jakarta.persistence.MappedSuperclass;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

/**
 * Lớp thực thể nền bổ sung created_at và updated_at.
 */
@Getter
@Setter
@MappedSuperclass
public abstract class BaseCreatedUpdatedEntity extends BaseCreatedEntity {

    @Column(name = "updated_at")
    private LocalDateTime updatedAt;

    @PrePersist
    protected void onCreateUpdatedTimestamp() {
        LocalDateTime now = LocalDateTime.now();
        if (getCreatedAt() == null) {
            setCreatedAt(now);
        }
        if (this.updatedAt == null) {
            this.updatedAt = now;
        }
    }

    @PreUpdate
    protected void onUpdateTimestamp() {
        this.updatedAt = LocalDateTime.now();
    }
}
