package com.ctu.nckh.foodrecommendation.common.util;

import java.text.Normalizer;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Locale;
import java.util.Set;

/**
 * Chuẩn hóa chuỗi tiếng Việt (Unicode NFD bỏ dấu) và tính độ tương đồng nguyên liệu 1-1 với Flask.
 */
public final class TextNormalizer {

    private TextNormalizer() {}

    public static String normalize(String input) {
        if (input == null) {
            return "";
        }
        String trimmed = input.trim().toLowerCase(Locale.ROOT);
        String nfd = Normalizer.normalize(trimmed, Normalizer.Form.NFD);
        String withoutAccents = nfd.replaceAll("\\p{InCombiningDiacriticalMarks}+", "")
                .replace('đ', 'd');
        return withoutAccents.replaceAll("\\s+", " ").trim();
    }

    /**
     * Tính độ tương đồng giữa tên nguyên liệu người dùng và nguyên liệu trong công thức.
     * Port trực tiếp từ RecipeSuggestionService._ingredient_similarity().
     */
    public static double ingredientSimilarity(String userName, String recipeName) {
        String userNorm = normalize(userName);
        String recipeNorm = normalize(recipeName);

        if (userNorm.isEmpty() || recipeNorm.isEmpty()) {
            return 0.0;
        }
        if (userNorm.equals(recipeNorm)) {
            return 1.0;
        }
        if (userNorm.contains(recipeNorm) || recipeNorm.contains(userNorm)) {
            return 0.92;
        }

        Set<String> userTokens = new HashSet<>(Arrays.asList(userNorm.split(" ")));
        Set<String> recipeTokens = new HashSet<>(Arrays.asList(recipeNorm.split(" ")));

        long overlapCount = userTokens.stream().filter(recipeTokens::contains).count();
        double tokenOverlap = (double) overlapCount / Math.max(1, recipeTokens.size());
        double seqRatio = sequenceSimilarity(userNorm, recipeNorm);

        return Math.max(tokenOverlap, seqRatio);
    }

    /**
     * Thuật toán Ratcliff/Obershelp tương đương difflib.SequenceMatcher.ratio() trong Python.
     */
    public static double sequenceSimilarity(String a, String b) {
        if (a == null || b == null) {
            return 0.0;
        }
        int totalLen = a.length() + b.length();
        if (totalLen == 0) {
            return 1.0;
        }
        int matches = countMatchingChars(a, 0, a.length(), b, 0, b.length());
        return (2.0 * matches) / totalLen;
    }

    private static int countMatchingChars(String a, int aStart, int aEnd, String b, int bStart, int bEnd) {
        int bestLen = 0;
        int bestA = 0;
        int bestB = 0;

        int aLen = aEnd - aStart;
        int bLen = bEnd - bStart;
        if (aLen == 0 || bLen == 0) {
            return 0;
        }

        int[][] dp = new int[aLen + 1][bLen + 1];
        for (int i = 1; i <= aLen; i++) {
            char ca = a.charAt(aStart + i - 1);
            for (int j = 1; j <= bLen; j++) {
                if (ca == b.charAt(bStart + j - 1)) {
                    dp[i][j] = dp[i - 1][j - 1] + 1;
                    if (dp[i][j] > bestLen) {
                        bestLen = dp[i][j];
                        bestA = aStart + i - bestLen;
                        bestB = bStart + j - bestLen;
                    }
                }
            }
        }

        if (bestLen == 0) {
            return 0;
        }

        int total = bestLen;
        if (bestA > aStart && bestB > bStart) {
            total += countMatchingChars(a, aStart, bestA, b, bStart, bestB);
        }
        if (bestA + bestLen < aEnd && bestB + bestLen < bEnd) {
            total += countMatchingChars(a, bestA + bestLen, aEnd, b, bestB + bestLen, bEnd);
        }
        return total;
    }
}
