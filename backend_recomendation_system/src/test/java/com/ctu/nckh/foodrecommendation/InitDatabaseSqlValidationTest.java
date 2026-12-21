package com.ctu.nckh.foodrecommendation;

import com.ctu.nckh.foodrecommendation.common.util.TextNormalizer;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class InitDatabaseSqlValidationTest {

    private static final List<String> RF_DETR_32_CLASSES = List.of(
            "beef", "bellpepper", "bittergourd", "bottlegourd", "broccoli", "cabbage", "carrot", "cauliflower",
            "chayote", "chicken", "chickenegg", "chickenleg", "chickenwin", "corn", "cucumber", "duckegg",
            "eggplant", "garlic", "ginger", "jicama", "okra", "onion", "pork", "potato", "pumpkin", "radish",
            "scallion", "shrimp", "spongegourd", "sweetpotato", "tofu", "tomato"
    );

    @Test
    void initDatabaseSqlExecutesCleanlyAndMatchesAllImagesAndRfDetrAliases() throws Exception {
        Path sqlPath = Path.of("database", "init_database.sql");
        assertTrue(Files.isRegularFile(sqlPath), "database/init_database.sql must exist");

        String rawSql = Files.readString(sqlPath, StandardCharsets.UTF_8);
        assertTrue(rawSql.contains("SET SQL_MODE = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION';"));
        assertTrue(rawSql.contains("START TRANSACTION;"));
        assertTrue(rawSql.contains("COMMIT;"));
        assertTrue(
                rawSql.indexOf("SET FOREIGN_KEY_CHECKS = 1;") < rawSql.indexOf("START TRANSACTION;"),
                "FOREIGN_KEY_CHECKS must be re-enabled before seed INSERTs so MySQL enforces FK integrity"
        );

        // Adapt MySQL-only session/engine/CHECK(JSON_VALID)/ANALYZE/transaction clauses for H2 MySQL-mode execution.
        // All domain CHECK constraints (cook_time_minutes > 0, servings > 0, step_number > 0, etc.) stay active in H2.
        String h2Sql = rawSql
                .replaceAll("(?is)DROP DATABASE IF EXISTS[^;]+;", "")
                .replaceAll("(?is)CREATE DATABASE IF NOT EXISTS[^;]+;", "")
                .replaceAll("(?im)^USE\\s+`?nckh`?;$", "")
                .replaceAll("(?im)^SET\\s+NAMES[^;]+;$", "")
                .replaceAll("(?im)^SET\\s+time_zone[^;]+;$", "")
                .replaceAll("(?im)^SET\\s+SQL_MODE[^;]+;$", "")
                .replaceAll("(?im)^START\\s+TRANSACTION;$", "")
                .replaceAll("(?im)^COMMIT;$", "")
                .replaceAll("(?is)ANALYZE TABLE[^;]+;", "")
                .replaceAll("(?i)\\s+CHECK\\s*\\((?:`[^`]+`\\s+IS\\s+NULL\\s+OR\\s+)?JSON_VALID\\(`[^`]+`\\)\\)", "")
                .replaceAll("(?i)\\s+ON UPDATE CURRENT_TIMESTAMP", "")
                .replaceAll("(?i)\\s*ENGINE=InnoDB\\s+DEFAULT\\s+CHARSET=utf8mb4\\s+COLLATE=utf8mb4_unicode_ci", "");

        ObjectMapper objectMapper = new ObjectMapper();
        Set<String> normalizedAliases = new HashSet<>();

        try (Connection conn = DriverManager.getConnection(
                "jdbc:h2:mem:init_sql_verify;MODE=MySQL;DATABASE_TO_LOWER=TRUE;DB_CLOSE_DELAY=-1", "sa", "");
             Statement stmt = conn.createStatement()) {

            for (String block : h2Sql.split(";\\s*\\R")) {
                String trimmed = block.replaceAll("(?m)^--.*$", "").trim();
                if (trimmed.isEmpty() || trimmed.toUpperCase().startsWith("SELECT ")) {
                    continue;
                }
                stmt.execute(trimmed);
            }

            assertEquals(5, countRows(stmt, "ingredient_categories"));
            assertEquals(47, countRows(stmt, "ingredients"));
            assertEquals(97, countRows(stmt, "recipes"));
            assertEquals(500, countRows(stmt, "recipe_ingredients"));
            assertEquals(150, countRows(stmt, "recipe_steps"));
            assertEquals(0, countRows(stmt, "users"));
            assertEquals(0, countRows(stmt, "favorite_recipes"));

            try (ResultSet rs = stmt.executeQuery("SELECT name, image_url, aliases FROM ingredients")) {
                while (rs.next()) {
                    normalizedAliases.add(TextNormalizer.normalize(rs.getString("name")));
                    String ingImageUrl = rs.getString("image_url");
                    if (ingImageUrl != null && !ingImageUrl.isBlank()) {
                        assertTrue(
                                Files.isRegularFile(Path.of("static").resolve(ingImageUrl)),
                                "Broken ingredient image_url for " + rs.getString("name") + ": " + ingImageUrl
                        );
                    }
                    String aliasesJson = rs.getString("aliases");
                    List<String> aliases = objectMapper.readValue(aliasesJson, new TypeReference<>() {});
                    for (String alias : aliases) {
                        normalizedAliases.add(TextNormalizer.normalize(alias));
                    }
                }
            }

            Path staticRoot = Path.of("static");
            Set<String> distinctCreatedAt = new HashSet<>();
            try (ResultSet rs = stmt.executeQuery("SELECT name, image_url, cook_time_minutes, created_at FROM recipes")) {
                while (rs.next()) {
                    String imageUrl = rs.getString("image_url");
                    Path imageFile = staticRoot.resolve(imageUrl);
                    assertTrue(
                            Files.isRegularFile(imageFile),
                            "Missing recipe image for " + rs.getString("name") + ": " + imageFile
                    );
                    assertTrue(
                            rs.getInt("cook_time_minutes") > 0,
                            "Non-positive cook_time_minutes for " + rs.getString("name")
                    );
                    distinctCreatedAt.add(rs.getString("created_at"));
                }
            }
            assertEquals(97, distinctCreatedAt.size(), "All 97 recipes should have distinct created_at for deterministic pagination");

            try (ResultSet rs = stmt.executeQuery(
                    "SELECT COUNT(*) FROM recipe_steps WHERE LOWER(description) LIKE '%bột mỳ%' "
                            + "OR LOWER(description) LIKE '% dấm %' OR LOWER(description) LIKE '%giaã%'")) {
                rs.next();
                assertEquals(0, rs.getInt(1), "OCR typos and Vietnamese spelling variants should be standardized");
            }
        }

        for (String rfClass : RF_DETR_32_CLASSES) {
            assertTrue(
                    normalizedAliases.contains(TextNormalizer.normalize(rfClass)),
                    "Missing RF-DETR alias in ingredients: " + rfClass
            );
        }
    }

    private int countRows(Statement stmt, String table) throws Exception {
        try (ResultSet rs = stmt.executeQuery("SELECT COUNT(*) FROM " + table)) {
            rs.next();
            return rs.getInt(1);
        }
    }
}
