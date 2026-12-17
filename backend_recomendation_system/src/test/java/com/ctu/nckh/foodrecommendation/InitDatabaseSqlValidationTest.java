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
        // Adapt MySQL-only session/engine/CHECK(JSON_VALID) clauses for H2 MySQL-mode execution.
        String h2Sql = rawSql
                .replaceAll("(?is)CREATE DATABASE IF NOT EXISTS[^;]+;", "")
                .replaceAll("(?im)^USE\\s+`?nckh`?;$", "")
                .replaceAll("(?im)^SET\\s+NAMES[^;]+;$", "")
                .replaceAll("(?im)^SET\\s+time_zone[^;]+;$", "")
                .replaceAll("(?i)\\s+CHECK\\s*\\(JSON_VALID\\(`[^`]+`\\)\\)", "")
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
            assertEquals(96, countRows(stmt, "recipes"));
            assertEquals(498, countRows(stmt, "recipe_ingredients"));
            assertEquals(148, countRows(stmt, "recipe_steps"));

            try (ResultSet rs = stmt.executeQuery("SELECT name, aliases FROM ingredients")) {
                while (rs.next()) {
                    normalizedAliases.add(TextNormalizer.normalize(rs.getString("name")));
                    String aliasesJson = rs.getString("aliases");
                    List<String> aliases = objectMapper.readValue(aliasesJson, new TypeReference<>() {});
                    for (String alias : aliases) {
                        normalizedAliases.add(TextNormalizer.normalize(alias));
                    }
                }
            }

            Path staticRoot = Path.of("static");
            try (ResultSet rs = stmt.executeQuery("SELECT name, image_url FROM recipes")) {
                while (rs.next()) {
                    String imageUrl = rs.getString("image_url");
                    Path imageFile = staticRoot.resolve(imageUrl);
                    assertTrue(
                            Files.isRegularFile(imageFile),
                            "Missing recipe image for " + rs.getString("name") + ": " + imageFile
                    );
                }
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
