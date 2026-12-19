package com.ctu.nckh.foodrecommendation.module.suggestion.service;

import com.ctu.nckh.foodrecommendation.common.client.AiServiceClient;
import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.common.util.MediaUrlResolver;
import com.ctu.nckh.foodrecommendation.common.util.TextNormalizer;
import com.ctu.nckh.foodrecommendation.config.MediaProperties;
import com.ctu.nckh.foodrecommendation.entity.Recipe;
import com.ctu.nckh.foodrecommendation.entity.RecipeIngredient;
import com.ctu.nckh.foodrecommendation.entity.RecipeStep;
import com.ctu.nckh.foodrecommendation.repository.RecipeRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.*;

/**
 * Nghiệp vụ gợi ý công thức: ưu tiên gọi AI Service RAG rồi làm giàu metadata/ảnh từ MySQL;
 * tự động dự phòng (DB fallback matching) khi AI Service tắt, lỗi mạng hoặc timeout để app vẫn hoạt động trơn tru.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class RecipeSuggestionServiceImpl implements RecipeSuggestionService {

    private static final double MATCH_THRESHOLD = 0.72;

    private final RecipeRepository recipeRepository;
    private final AiServiceClient aiServiceClient;
    private final MediaProperties mediaProperties;
    private final TransactionTemplate transactionTemplate;

    @Override
    public Map<String, Object> generateRecipeSuggestion(
            List<String> userIngredients,
            Map<String, Object> preferences,
            Integer limitRecipes
    ) {
        if (userIngredients == null || userIngredients.isEmpty()) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Danh sách nguyên liệu không được rỗng");
        }

        // Bước 1: Tải ứng viên & chuyển sang cấu trúc dữ liệu thuần trong Transaction ngắn, sau đó giải phóng connection
        List<RecipeCandidate> candidates = transactionTemplate.execute(status -> loadCandidates(userIngredients, preferences, limitRecipes));
        if (candidates == null || candidates.isEmpty()) {
            return emptySuggestion("Không tìm thấy công thức phù hợp trong cơ sở dữ liệu");
        }

        // Bước 2: Gọi AI Service RAG NGOÀI transaction DB
        try {
            Map<String, Object> aiPayload = new LinkedHashMap<>();
            aiPayload.put("user_ingredients", userIngredients);
            aiPayload.put("recipes", candidates.stream().map(c -> c.aiPayload).toList());
            aiPayload.put("top_k", 5);
            aiPayload.put("preferences", preferences != null ? preferences : Collections.emptyMap());

            Map<String, Object> aiResponse = aiServiceClient.suggestRecipe(aiPayload);
            if (aiResponse != null && (aiResponse.get("best_recipe") != null || aiResponse.get("recipe_id") != null)) {
                return enrichAiSuggestionWithDbMetadata(aiResponse, candidates);
            }
        } catch (Exception ex) {
            log.warn("AI Service RAG suggestion failed ({}). Falling back to DB matching.", ex.getMessage());
        }

        // Bước 3: Fallback chấm điểm tương đồng nguyên liệu tại Backend
        List<ScoredRecipe> scored = rankRecipes(userIngredients, candidates);
        if (scored.isEmpty()) {
            return emptySuggestion("Không tìm thấy công thức phù hợp với nguyên liệu hiện có");
        }

        return buildDbSuggestionResponse(scored);
    }

    @Override
    public Map<String, Object> getRecipeDetail(String recipeId) {
        return transactionTemplate.execute(status -> {
            Recipe recipe = recipeRepository.findById(recipeId).orElse(null);
            if (recipe == null) {
                return null;
            }
            return toAiRecipePayload(recipe, false);
        });
    }

    @Override
    public Map<String, Object> getHealthStatus() {
        AiServiceClient.AiHealthStatus aiStatus = aiServiceClient.checkHealth();
        boolean aiOnline = aiStatus != null && aiStatus.online();

        Map<String, Object> serviceStatus = new LinkedHashMap<>();
        serviceStatus.put("status", "healthy");
        serviceStatus.put("ai_service_online", aiOnline);
        serviceStatus.put("message", aiOnline
                ? "Recipe suggestion is ready (Live AI RAG connected)"
                : "Recipe suggestion is ready (DB matching fallback active)");
        return serviceStatus;
    }

    private List<RecipeCandidate> loadCandidates(
            List<String> userIngredients,
            Map<String, Object> preferences,
            Integer limit
    ) {
        int safeLimit = (limit != null && limit > 0) ? Math.min(limit, 100) : 50;
        List<Recipe> recipes = recipeRepository.findDistinctByIngredientNames(userIngredients, PageRequest.of(0, safeLimit));
        if (recipes.isEmpty()) {
            recipes = recipeRepository.findAll(PageRequest.of(0, safeLimit)).getContent();
        }

        if (preferences != null && !preferences.isEmpty()) {
            recipes = applyPreferences(recipes, preferences);
        }

        List<RecipeCandidate> result = new ArrayList<>();
        for (Recipe r : recipes) {
            List<String> ingredientNames = r.getRecipeIngredients().stream()
                    .map(RecipeIngredient::getIngredient)
                    .filter(Objects::nonNull)
                    .map(i -> i.getName() == null ? "" : i.getName().trim())
                    .filter(s -> !s.isEmpty())
                    .toList();

            result.add(new RecipeCandidate(
                    r.getId(),
                    r.getName() == null ? "" : r.getName().trim(),
                    r.getDescription(),
                    MediaUrlResolver.resolveImageUrl(r.getImageUrl(), r.getName(),
                            mediaProperties.getPublicUrl(), mediaProperties.getStaticRootPath()),
                    r.getCookTimeMinutes(),
                    r.getDifficulty(),
                    r.getServings(),
                    ingredientNames,
                    toAiRecipePayload(r, true)
            ));
        }
        return result;
    }

    private List<Recipe> applyPreferences(List<Recipe> recipes, Map<String, Object> preferences) {
        List<Recipe> filtered = new ArrayList<>(recipes);

        Object diffObj = preferences.get("difficulty");
        if (diffObj != null && !String.valueOf(diffObj).isBlank()) {
            String diffNorm = TextNormalizer.normalize(String.valueOf(diffObj));
            filtered = filtered.stream()
                    .filter(r -> TextNormalizer.normalize(r.getDifficulty()).equals(diffNorm))
                    .toList();
        }

        Object cookMaxObj = preferences.get("cook_time_max");
        if (cookMaxObj instanceof Number num) {
            int maxMin = num.intValue();
            filtered = filtered.stream()
                    .filter(r -> r.getCookTimeMinutes() != null && r.getCookTimeMinutes() <= maxMin)
                    .toList();
        }

        Object cuisineObj = preferences.get("cuisine_type");
        if (cuisineObj != null && !String.valueOf(cuisineObj).isBlank()) {
            String cuisineNorm = TextNormalizer.normalize(String.valueOf(cuisineObj));
            filtered = filtered.stream()
                    .filter(r -> TextNormalizer.normalize(r.getCuisineType()).equals(cuisineNorm))
                    .toList();
        }

        Object dietObj = preferences.get("diet_tags");
        if (dietObj instanceof List<?> tags && !tags.isEmpty()) {
            Set<String> required = new HashSet<>();
            for (Object t : tags) {
                String norm = TextNormalizer.normalize(String.valueOf(t));
                if (!norm.isEmpty()) required.add(norm);
            }
            if (!required.isEmpty()) {
                filtered = filtered.stream()
                        .filter(r -> {
                            Set<String> recipeTags = new HashSet<>();
                            if (r.getDietTags() != null) {
                                for (String rt : r.getDietTags()) {
                                    recipeTags.add(TextNormalizer.normalize(rt));
                                }
                            }
                            return recipeTags.containsAll(required);
                        })
                        .toList();
            }
        }

        return filtered.isEmpty() ? recipes : filtered;
    }

    private List<ScoredRecipe> rankRecipes(List<String> userIngredients, List<RecipeCandidate> candidates) {
        List<String> normalizedUser = userIngredients.stream()
                .map(TextNormalizer::normalize)
                .filter(s -> !s.isEmpty())
                .toList();
        if (normalizedUser.isEmpty()) {
            return Collections.emptyList();
        }

        List<ScoredRecipe> scored = new ArrayList<>();
        for (RecipeCandidate candidate : candidates) {
            if (candidate.ingredientNames.isEmpty()) {
                continue;
            }

            List<String> matchedRecipeIngs = new ArrayList<>();
            List<String> missingIngs = new ArrayList<>();

            for (String recipeIng : candidate.ingredientNames) {
                double bestSim = 0.0;
                for (String userIng : normalizedUser) {
                    double sim = TextNormalizer.ingredientSimilarity(userIng, recipeIng);
                    if (sim > bestSim) {
                        bestSim = sim;
                    }
                }
                if (bestSim >= MATCH_THRESHOLD) {
                    matchedRecipeIngs.add(recipeIng);
                } else {
                    missingIngs.add(recipeIng);
                }
            }

            if (matchedRecipeIngs.isEmpty()) {
                continue;
            }

            int totalRecipe = candidate.ingredientNames.size();
            int matchedCount = matchedRecipeIngs.size();
            int missingCount = missingIngs.size();

            double coverageScore = (double) matchedCount / Math.max(1, totalRecipe);
            double availabilityScore = (double) matchedCount / Math.max(1, normalizedUser.size());
            double rawScore = (coverageScore * 0.8) + (availabilityScore * 0.2);
            double matchScore = BigDecimal.valueOf(rawScore).setScale(4, RoundingMode.HALF_UP).doubleValue();

            scored.add(new ScoredRecipe(
                    candidate,
                    matchScore,
                    matchedCount,
                    missingCount,
                    matchedRecipeIngs,
                    missingIngs
            ));
        }

        scored.sort((a, b) -> {
            int cmpScore = Double.compare(b.matchScore, a.matchScore);
            if (cmpScore != 0) return cmpScore;
            int cmpMatched = Integer.compare(b.matchedCount, a.matchedCount);
            if (cmpMatched != 0) return cmpMatched;
            return Integer.compare(a.missingCount, b.missingCount);
        });
        return scored;
    }

    private Map<String, Object> buildDbSuggestionResponse(List<ScoredRecipe> scored) {
        ScoredRecipe best = scored.get(0);
        RecipeCandidate bestRecipe = best.candidate;

        Map<String, Object> bestPayload = new LinkedHashMap<>();
        bestPayload.put("id", bestRecipe.id);
        bestPayload.put("name", bestRecipe.name);
        bestPayload.put("match_score", best.matchScore);
        bestPayload.put("matched_ingredients", best.matchedIngredients);
        bestPayload.put("matched_count", best.matchedCount);
        bestPayload.put("total_ingredients", best.matchedCount + best.missingCount);
        bestPayload.put("image_url", bestRecipe.imageUrl);
        bestPayload.put("cook_time_minutes", bestRecipe.cookTimeMinutes);
        bestPayload.put("difficulty", bestRecipe.difficulty);
        bestPayload.put("servings", bestRecipe.servings);

        List<Map<String, Object>> alternatives = new ArrayList<>();
        for (int i = 1; i < Math.min(scored.size(), 4); i++) {
            ScoredRecipe alt = scored.get(i);
            Map<String, Object> altMap = new LinkedHashMap<>();
            altMap.put("id", alt.candidate.id);
            altMap.put("name", alt.candidate.name);
            altMap.put("matched_count", alt.matchedCount);
            altMap.put("missing_count", alt.missingCount);
            altMap.put("matched_ingredients", alt.matchedIngredients);
            altMap.put("missing_ingredients", alt.missingIngredients);
            altMap.put("image_url", alt.candidate.imageUrl);
            altMap.put("cook_time_minutes", alt.candidate.cookTimeMinutes);
            altMap.put("difficulty", alt.candidate.difficulty);
            altMap.put("description", alt.candidate.description);
            alternatives.add(altMap);
        }

        String stepsStr = String.valueOf(bestRecipe.aiPayload.getOrDefault("steps", ""));
        List<String> instructions = Arrays.stream(stepsStr.split("\n"))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .toList();

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("best_recipe", bestPayload);
        result.put("recipe_id", bestRecipe.id);
        result.put("reason", String.format("Tìm thấy công thức khớp %d/%d nguyên liệu cần thiết.",
                best.matchedCount, best.matchedCount + best.missingCount));
        result.put("image_url", bestRecipe.imageUrl);
        result.put("cook_time_minutes", bestRecipe.cookTimeMinutes);
        result.put("difficulty", bestRecipe.difficulty);
        result.put("servings", bestRecipe.servings);
        result.put("matched_ingredients", best.matchedIngredients);
        result.put("missing_ingredients", best.missingIngredients);
        result.put("substitutions", Collections.emptyList());
        result.put("instructions", instructions);
        result.put("alternative_recipes", alternatives);
        result.put("source", "db_fallback");
        return result;
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> enrichAiSuggestionWithDbMetadata(
            Map<String, Object> aiResponse,
            List<RecipeCandidate> candidates
    ) {
        Map<String, Object> enriched = new LinkedHashMap<>(aiResponse);
        Map<String, RecipeCandidate> byId = new HashMap<>();
        Map<String, RecipeCandidate> byName = new HashMap<>();
        for (RecipeCandidate c : candidates) {
            byId.put(c.id, c);
            byName.put(TextNormalizer.normalize(c.name), c);
        }

        String recipeId = enriched.get("recipe_id") != null ? String.valueOf(enriched.get("recipe_id")).trim() : "";
        String bestName = "";
        if (enriched.get("best_recipe") instanceof String s) {
            bestName = s.trim();
        } else if (enriched.get("best_recipe") instanceof Map<?, ?> bestMap && bestMap.get("name") != null) {
            bestName = String.valueOf(bestMap.get("name")).trim();
        }

        RecipeCandidate matched = byId.get(recipeId);
        if (matched == null && !bestName.isEmpty()) {
            matched = byName.get(TextNormalizer.normalize(bestName));
        }

        if (matched != null) {
            enriched.put("recipe_id", matched.id);
            enriched.put("image_url", matched.imageUrl);
            if (enriched.get("cook_time_minutes") == null) enriched.put("cook_time_minutes", matched.cookTimeMinutes);
            if (enriched.get("difficulty") == null) enriched.put("difficulty", matched.difficulty);
            if (enriched.get("servings") == null) enriched.put("servings", matched.servings);
        }

        if (enriched.get("alternative_recipes") instanceof List<?> rawAlts) {
            List<Map<String, Object>> enrichedAlts = new ArrayList<>();
            for (Object item : rawAlts) {
                if (item instanceof Map<?, ?> altRaw) {
                    Map<String, Object> altCopy = new LinkedHashMap<>((Map<String, Object>) altRaw);
                    String altId = altCopy.get("id") != null ? String.valueOf(altCopy.get("id")).trim() : "";
                    RecipeCandidate altCand = byId.get(altId);
                    if (altCand == null && altCopy.get("name") != null) {
                        altCand = byName.get(TextNormalizer.normalize(String.valueOf(altCopy.get("name"))));
                    }
                    if (altCand != null) {
                        altCopy.put("id", altCand.id);
                        altCopy.put("image_url", altCand.imageUrl);
                        if (altCopy.get("cook_time_minutes") == null) altCopy.put("cook_time_minutes", altCand.cookTimeMinutes);
                        if (altCopy.get("difficulty") == null) altCopy.put("difficulty", altCand.difficulty);
                        if (altCopy.get("description") == null) altCopy.put("description", altCand.description);
                    }
                    enrichedAlts.add(altCopy);
                }
            }
            enriched.put("alternative_recipes", enrichedAlts);
        }

        enriched.putIfAbsent("source", "ai_rag");
        return enriched;
    }

    private Map<String, Object> emptySuggestion(String reason) {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("best_recipe", null);
        result.put("recipe_id", null);
        result.put("reason", reason);
        result.put("image_url", null);
        result.put("cook_time_minutes", null);
        result.put("difficulty", null);
        result.put("servings", null);
        result.put("matched_ingredients", Collections.emptyList());
        result.put("missing_ingredients", Collections.emptyList());
        result.put("substitutions", Collections.emptyList());
        result.put("instructions", Collections.emptyList());
        result.put("alternative_recipes", Collections.emptyList());
        return result;
    }

    private Map<String, Object> toAiRecipePayload(Recipe r, boolean ragStepFormat) {
        List<Map<String, Object>> ingredients = new ArrayList<>();
        for (RecipeIngredient ri : r.getRecipeIngredients()) {
            if (ri.getIngredient() != null) {
                Map<String, Object> ing = new LinkedHashMap<>();
                ing.put("name", ri.getIngredient().getName() == null ? "" : ri.getIngredient().getName().trim());
                ing.put("quantity", ri.getQuantity() == null ? "" : ri.getQuantity().trim());
                ing.put("unit", ri.getUnit() == null ? "" : ri.getUnit().trim());
                ingredients.add(ing);
            }
        }

        StringBuilder stepsSb = new StringBuilder();
        for (RecipeStep step : r.getSteps()) {
            if (ragStepFormat) {
                String title = (step.getTitle() != null && !step.getTitle().isBlank())
                        ? "**" + step.getTitle() + "**" : "";
                stepsSb.append("Bước ").append(step.getStepNumber()).append(": ")
                        .append(title).append(step.getDescription());
                if (step.getTip() != null && !step.getTip().isBlank()) {
                    stepsSb.append(" (Mẹo: ").append(step.getTip()).append(")");
                }
                stepsSb.append("\n");
            } else {
                if (step.getTitle() != null && !step.getTitle().isBlank()) {
                    stepsSb.append(step.getStepNumber()).append(". ").append(step.getTitle())
                            .append(": ").append(step.getDescription()).append("\n");
                } else {
                    stepsSb.append(step.getStepNumber()).append(". ").append(step.getDescription()).append("\n");
                }
            }
        }

        Map<String, Object> map = new LinkedHashMap<>();
        map.put("id", r.getId());
        map.put("name", r.getName() == null ? "" : r.getName().trim());
        map.put("description", r.getDescription() == null ? "" : r.getDescription());
        map.put("steps", stepsSb.toString().trim());
        map.put("ingredients", ingredients);
        map.put("image_url", MediaUrlResolver.resolveImageUrl(r.getImageUrl(), r.getName(),
                mediaProperties.getPublicUrl(), mediaProperties.getStaticRootPath()));
        map.put("cook_time_minutes", r.getCookTimeMinutes());
        map.put("difficulty", r.getDifficulty());
        map.put("servings", r.getServings());
        map.put("cuisine_type", r.getCuisineType());
        return map;
    }

    private record RecipeCandidate(
            String id,
            String name,
            String description,
            String imageUrl,
            Integer cookTimeMinutes,
            String difficulty,
            Integer servings,
            List<String> ingredientNames,
            Map<String, Object> aiPayload
    ) {}

    private record ScoredRecipe(
            RecipeCandidate candidate,
            double matchScore,
            int matchedCount,
            int missingCount,
            List<String> matchedIngredients,
            List<String> missingIngredients
    ) {}
}
