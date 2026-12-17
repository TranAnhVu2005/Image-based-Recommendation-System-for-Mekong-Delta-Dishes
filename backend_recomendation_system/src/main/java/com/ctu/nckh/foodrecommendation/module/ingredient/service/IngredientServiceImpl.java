package com.ctu.nckh.foodrecommendation.module.ingredient.service;

import com.ctu.nckh.foodrecommendation.common.dto.PaginatedResponse;
import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.common.util.TextNormalizer;
import com.ctu.nckh.foodrecommendation.config.CacheConfig;
import com.ctu.nckh.foodrecommendation.entity.Ingredient;
import com.ctu.nckh.foodrecommendation.entity.IngredientCategory;
import com.ctu.nckh.foodrecommendation.module.ingredient.dto.IngredientDTO;
import com.ctu.nckh.foodrecommendation.module.ingredient.mapper.IngredientMapper;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.CreateIngredientRequest;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.UpdateIngredientRequest;
import com.ctu.nckh.foodrecommendation.repository.IngredientCategoryRepository;
import com.ctu.nckh.foodrecommendation.repository.IngredientRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Nghiệp vụ quản lý nguyên liệu và bộ nhớ đệm tra cứu chuẩn hóa cho Scan.
 */
@Service
@RequiredArgsConstructor
public class IngredientServiceImpl implements IngredientService {

    /** 32 lớp nguyên liệu thuộc tập dữ liệu huấn luyện RF-DETR-Medium v5. */
    private static final Set<String> AI_DATASET_CLASSES = Set.of(
            "beef", "bellpepper", "bittergourd", "bottlegourd", "broccoli", "cabbage", "carrot", "cauliflower",
            "chayote", "chicken", "chickenegg", "chickenleg", "chickenwin", "corn", "cucumber", "duckegg",
            "eggplant", "garlic", "ginger", "jicama", "okra", "onion", "pork", "potato", "pumpkin", "radish",
            "scallion", "shrimp", "spongegourd", "sweetpotato", "tofu", "tomato"
    );

    /** Tên tiếng Việt chuẩn hóa (không dấu) tương ứng 32 lớp dataset để tương thích cả DB chưa nạp aliases. */
    private static final Set<String> AI_DATASET_VIETNAMESE_NAMES = Set.of(
            "thit bo", "ot chuong", "muop dang", "bi dao", "bong cai xanh", "bap cai", "ca rot", "sup lo",
            "su su", "thit ga", "trung ga", "dui ga", "canh ga", "ngo", "dua chuot", "trung vit",
            "ca tim", "toi", "gung", "cu dau", "dau bap", "hanh tay", "thit lon", "khoai tay", "bi do",
            "cu cai", "hanh la", "tom", "muop huong", "khoai lang", "dau phu", "ca chua"
    );

    private final IngredientRepository ingredientRepository;
    private final IngredientCategoryRepository categoryRepository;
    private final IngredientMapper ingredientMapper;

    @Override
    public PaginatedResponse<IngredientDTO> getAllIngredients(
            int page, int perPage, String categoryId, Boolean isPopular, String search) {
        int safePage = Math.max(1, page);
        int safePerPage = (perPage < 1 || perPage > 100) ? 20 : perPage;
        String cleanSearch = (search == null || search.isBlank()) ? null : search.trim();
        String cleanCategoryId = (categoryId == null || categoryId.isBlank()) ? null : categoryId.trim();

        Page<Ingredient> pageData = ingredientRepository.searchIngredients(
                cleanCategoryId,
                isPopular,
                cleanSearch,
                PageRequest.of(safePage - 1, safePerPage, Sort.by(Sort.Direction.DESC, "createdAt"))
        );

        List<IngredientDTO> items = pageData.getContent()
                .stream()
                .map(i -> ingredientMapper.toIngredientDto(i, true))
                .toList();

        return PaginatedResponse.of(items, pageData.getTotalElements(), safePage, safePerPage,
                "Ingredients retrieved successfully");
    }

    @Override
    public IngredientDTO getIngredientById(String ingredientId) {
        Ingredient entity = ingredientRepository.findById(ingredientId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Ingredient not found"));
        return ingredientMapper.toIngredientDto(entity, true);
    }

    @Override
    public List<IngredientDTO> getPopularIngredients(int limit) {
        int safeLimit = (limit < 1 || limit > 100) ? 10 : limit;
        return ingredientRepository.findByIsPopularTrue(PageRequest.of(0, safeLimit))
                .stream()
                .map(i -> ingredientMapper.toIngredientDto(i, true))
                .toList();
    }

    @Override
    public List<IngredientDTO> getRandomIngredients(int limit, String categoryId, boolean datasetOnly) {
        int safeLimit = (limit < 1 || limit > 100) ? 10 : limit;
        String cleanCat = (categoryId == null || categoryId.isBlank()) ? null : categoryId.trim();

        if (!datasetOnly) {
            return ingredientRepository.findRandomIngredients(cleanCat, safeLimit)
                    .stream()
                    .map(i -> ingredientMapper.toIngredientDto(i, true))
                    .toList();
        }

        List<Ingredient> candidates = (cleanCat == null)
                ? ingredientRepository.findAll()
                : ingredientRepository.findByCategoryIdOrderByNameAsc(cleanCat);

        List<Ingredient> filtered = new ArrayList<>(candidates.stream()
                .filter(this::isAiDatasetIngredient)
                .toList());
        Collections.shuffle(filtered);

        return filtered.stream()
                .limit(safeLimit)
                .map(i -> ingredientMapper.toIngredientDto(i, true))
                .toList();
    }

    private boolean isAiDatasetIngredient(Ingredient ingredient) {
        if (AI_DATASET_VIETNAMESE_NAMES.contains(TextNormalizer.normalize(ingredient.getName()))) {
            return true;
        }
        if (ingredient.getAliases() != null) {
            for (String alias : ingredient.getAliases()) {
                if (AI_DATASET_CLASSES.contains(TextNormalizer.normalize(alias))) {
                    return true;
                }
            }
        }
        return false;
    }

    @Override
    public List<IngredientDTO> getIngredientsByCategory(String categoryId, Integer limit) {
        List<Ingredient> items = (limit != null && limit > 0)
                ? ingredientRepository.findByCategoryIdOrderByNameAsc(categoryId, PageRequest.of(0, limit))
                : ingredientRepository.findByCategoryIdOrderByNameAsc(categoryId);
        return items.stream()
                .map(i -> ingredientMapper.toIngredientDto(i, false))
                .toList();
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_INGREDIENT_LOOKUP, allEntries = true)
    public IngredientDTO createIngredient(CreateIngredientRequest request) {
        if (ingredientRepository.existsByName(request.getName().trim())) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Ingredient '" + request.getName() + "' already exists");
        }
        IngredientCategory category = categoryRepository.findById(request.getCategoryId())
                .orElseThrow(() -> new AppException(ErrorCode.BAD_REQUEST,
                        "Category '" + request.getCategoryId() + "' not found"));

        Ingredient entity = new Ingredient();
        entity.setName(request.getName().trim());
        entity.setIcon(request.getIcon().trim());
        entity.setCategory(category);
        entity.setImageUrl(request.getImageUrl());
        entity.setIsPopular(Boolean.TRUE.equals(request.getIsPopular()));
        entity.setAliases(request.getAliases() != null ? request.getAliases() : Collections.emptyList());

        return ingredientMapper.toIngredientDto(ingredientRepository.save(entity), true);
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_INGREDIENT_LOOKUP, allEntries = true)
    public IngredientDTO updateIngredient(String ingredientId, UpdateIngredientRequest request) {
        Ingredient entity = ingredientRepository.findById(ingredientId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Ingredient '" + ingredientId + "' not found"));

        if (request.getCategoryId() != null && !request.getCategoryId().isBlank()) {
            IngredientCategory category = categoryRepository.findById(request.getCategoryId())
                    .orElseThrow(() -> new AppException(ErrorCode.BAD_REQUEST,
                            "Category '" + request.getCategoryId() + "' not found"));
            entity.setCategory(category);
        }
        if (request.getName() != null) entity.setName(request.getName().trim());
        if (request.getIcon() != null) entity.setIcon(request.getIcon().trim());
        if (request.getImageUrl() != null) entity.setImageUrl(request.getImageUrl());
        if (request.getIsPopular() != null) entity.setIsPopular(request.getIsPopular());
        if (request.getAliases() != null) entity.setAliases(request.getAliases());

        return ingredientMapper.toIngredientDto(ingredientRepository.save(entity), true);
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_INGREDIENT_LOOKUP, allEntries = true)
    public Map<String, String> deleteIngredient(String ingredientId) {
        Ingredient entity = ingredientRepository.findById(ingredientId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Ingredient '" + ingredientId + "' not found"));
        ingredientRepository.delete(entity);
        return Map.of("message", "Ingredient '" + entity.getName() + "' deleted successfully");
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_INGREDIENT_LOOKUP, allEntries = true)
    public List<IngredientDTO> bulkCreateIngredients(List<CreateIngredientRequest> requests) {
        if (requests == null || requests.isEmpty()) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Request body cannot be empty");
        }
        return requests.stream().map(this::createIngredient).toList();
    }

    @Override
    @Cacheable(value = CacheConfig.CACHE_INGREDIENT_LOOKUP)
    public Map<String, IngredientDTO> getNormalizedIngredientLookup() {
        Map<String, IngredientDTO> lookup = new LinkedHashMap<>();
        for (Ingredient ingredient : ingredientRepository.findAll()) {
            IngredientDTO dto = ingredientMapper.toIngredientDto(ingredient, true);
            String normName = TextNormalizer.normalize(ingredient.getName());
            if (!normName.isEmpty()) {
                lookup.put(normName, dto);
            }
            if (ingredient.getAliases() != null) {
                for (String alias : ingredient.getAliases()) {
                    String normAlias = TextNormalizer.normalize(alias);
                    if (!normAlias.isEmpty()) {
                        lookup.put(normAlias, dto);
                    }
                }
            }
        }
        return lookup;
    }
}
