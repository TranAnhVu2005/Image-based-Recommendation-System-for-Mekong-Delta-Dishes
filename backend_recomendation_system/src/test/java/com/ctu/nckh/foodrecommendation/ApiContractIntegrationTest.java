package com.ctu.nckh.foodrecommendation;

import com.ctu.nckh.foodrecommendation.common.client.AiServiceClient;
import com.ctu.nckh.foodrecommendation.common.client.AiServiceException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ApiContractIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @MockitoBean
    private AiServiceClient aiServiceClient;

    @Test
    void fullParityFlowAcrossAllSixModules() throws Exception {
        // 1. Health check (3-tier live telemetry: Backend + AI Service)
        when(aiServiceClient.checkHealth()).thenReturn(new AiServiceClient.AiHealthStatus(
                true,
                "healthy",
                "rfdetr",
                true,
                List.of("rfdetr", "rtdetr"),
                96,
                "gemini",
                "gemini-2.5-flash",
                true,
                14L,
                null
        ));

        mockMvc.perform(get("/health"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.service").value("food-recommendation-be"))
                .andExpect(jsonPath("$.ai_service.online").value(true))
                .andExpect(jsonPath("$.ai_service.active_detector").value("rfdetr"))
                .andExpect(jsonPath("$.ai_service.detector_loaded").value(true))
                .andExpect(jsonPath("$.ai_service.rag_recipes_count").value(96))
                .andExpect(jsonPath("$.ai_service.llm_provider").value("gemini"));

        mockMvc.perform(get("/api/recipe/health"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.service_status.status").value("healthy"))
                .andExpect(jsonPath("$.service_status.ai_service_online").value(true));

        // 2. Category + Ingredient CRUD (snake_case)
        MvcResult catRes = mockMvc.perform(post("/api/categories")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"slug":"rau-cu","name":"Rau củ","icon":"🥬","sort_order":1}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.sort_order").value(1))
                .andReturn();

        String categoryId = objectMapper.readTree(catRes.getResponse().getContentAsString())
                .at("/data/id").asText();

        MvcResult ingRes = mockMvc.perform(post("/api/ingredients")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(String.format("""
                                {"name":"Cà chua","icon":"🍅","category_id":"%s","is_popular":true,"aliases":["tomato"]}
                                """, categoryId)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.category_id").value(categoryId))
                .andExpect(jsonPath("$.data.is_popular").value(true))
                .andReturn();

        String ingredientId = objectMapper.readTree(ingRes.getResponse().getContentAsString())
                .at("/data/id").asText();

        mockMvc.perform(get("/api/ingredients").param("page", "1").param("per_page", "20"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.pagination.total").value(greaterThanOrEqualTo(1)))
                .andExpect(jsonPath("$.pagination.per_page").value(20));

        // Tạo thêm gia vị không thuộc 32 lớp dataset AI để xác thực tham số dataset_only=true
        mockMvc.perform(post("/api/ingredients")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(String.format("""
                                {"name":"Hạt nêm","icon":"🧂","category_id":"%s","is_popular":false,"aliases":["seasoning powder"]}
                                """, categoryId)))
                .andExpect(status().isCreated());

        mockMvc.perform(get("/api/ingredients/random")
                        .param("limit", "10")
                        .param("dataset_only", "true"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data", hasSize(1)))
                .andExpect(jsonPath("$.data[0].name").value("Cà chua"));

        // 3. Recipe CRUD
        MvcResult recipeRes = mockMvc.perform(post("/api/recipes")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(String.format("""
                                {
                                  "name": "Canh cà chua",
                                  "description": "Món canh đơn giản",
                                  "image_url": "images/canh_ca_chua.jpg",
                                  "cook_time_minutes": 15,
                                  "difficulty": "easy",
                                  "servings": 2,
                                  "ingredients": [{"ingredient_id": "%s", "quantity": "2", "unit": "quả"}],
                                  "steps": [{"step_number": 1, "title": "Nấu", "description": "Đun sôi với cà chua"}]
                                }
                                """, ingredientId)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.cook_time_minutes").value(15))
                .andExpect(jsonPath("$.data.ingredients[0].name").value("Cà chua"))
                .andReturn();

        String recipeId = objectMapper.readTree(recipeRes.getResponse().getContentAsString())
                .at("/data/id").asText();

        mockMvc.perform(get("/api/recipes")
                        .param("ingredient", "Cà chua")
                        .param("difficulty", "EASY"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].id").value(recipeId));

        // 4. Pantry Upsert + Get + Delete
        MvcResult pantryRes = mockMvc.perform(post("/api/pantry")
                        .header("X-User-Id", "user-test-1")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(String.format("""
                                {"ingredient_id":"%s","quantity":"500g"}
                                """, ingredientId)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.user_id").value("user-test-1"))
                .andReturn();

        String pantryId = objectMapper.readTree(pantryRes.getResponse().getContentAsString())
                .at("/data/id").asText();

        mockMvc.perform(get("/api/pantry").header("X-User-Id", "user-test-1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data", hasSize(1)));

        mockMvc.perform(delete("/api/pantry/" + pantryId).header("X-User-Id", "user-test-1"))
                .andExpect(status().isOk());

        // 5a. Recipe Suggestion (Live AI Service RAG enriched with MySQL metadata)
        when(aiServiceClient.suggestRecipe(anyMap())).thenReturn(Map.of(
                "best_recipe", "Canh cà chua",
                "recipe_id", recipeId,
                "reason", "Phù hợp nhất với cà chua tươi.",
                "matched_ingredients", List.of("Cà chua"),
                "missing_ingredients", List.of(),
                "substitutions", List.of(),
                "instructions", List.of("Bước 1: Đun sôi với cà chua"),
                "alternative_recipes", List.of(),
                "source", "ai_rag"
        ));

        mockMvc.perform(post("/api/recipe/suggest")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"ingredients":["Cà chua"]}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.recipe_id").value(recipeId))
                .andExpect(jsonPath("$.data.cook_time_minutes").value(15))
                .andExpect(jsonPath("$.data.difficulty").value("easy"))
                .andExpect(jsonPath("$.data.servings").value(2))
                .andExpect(jsonPath("$.data.source").value("ai_rag"));

        // 5b. Recipe Suggestion (DB Fallback when AI Service throws)
        when(aiServiceClient.suggestRecipe(anyMap())).thenThrow(new AiServiceException("Offline", 503));

        mockMvc.perform(post("/api/recipe/suggest")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"ingredients":["Cà chua"]}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.best_recipe.id").value(recipeId))
                .andExpect(jsonPath("$.data.matched_ingredients[0]").value("Cà chua"))
                .andExpect(jsonPath("$.data.source").value("db_fallback"));

        // 6. Scan Image (Mock AI Vision with bbox/telemetry + DB matching + persistence across GET)
        byte[] jpegHeader = new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 0x00, 0x01};
        MockMultipartFile imageFile = new MockMultipartFile("image", "tomato.jpg", "image/jpeg", jpegHeader);

        when(aiServiceClient.detectIngredients(any(), anyString(), anyString(), any()))
                .thenReturn(new AiServiceClient.VisionDetectionResult(
                        List.of(Map.of(
                                "name", "Cà chua",
                                "label_en", "tomato",
                                "confidence", 0.94,
                                "bbox", List.of(10, 20, 150, 180)
                        )),
                        null,
                        "rfdetr",
                        42.5,
                        Map.of("width", 640, "height", 480)
                ));

        MvcResult scanRes = mockMvc.perform(multipart("/api/scan")
                        .file(imageFile)
                        .header("X-User-Id", "user-test-1"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.model_name").value("rfdetr"))
                .andExpect(jsonPath("$.data.inference_time_ms").value(42.5))
                .andExpect(jsonPath("$.data.image_size.width").value(640))
                .andExpect(jsonPath("$.data.image_size.height").value(480))
                .andExpect(jsonPath("$.data.ingredients[0].label_en").value("tomato"))
                .andExpect(jsonPath("$.data.ingredients[0].bbox[0]").value(10))
                .andExpect(jsonPath("$.data.matched_ingredient_names[0]").value("Cà chua"))
                .andExpect(jsonPath("$.data.recipe_suggestion.best_recipe.id").value(recipeId))
                .andReturn();

        JsonNode scanJson = objectMapper.readTree(scanRes.getResponse().getContentAsString());
        String scanId = scanJson.at("/data/id").asText();
        mockMvc.perform(get("/api/scan/" + scanId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.id").value(scanId))
                .andExpect(jsonPath("$.data.model_name").value("rfdetr"))
                .andExpect(jsonPath("$.data.inference_time_ms").value(42.5))
                .andExpect(jsonPath("$.data.image_size.width").value(640))
                .andExpect(jsonPath("$.data.ingredients[0].bbox[2]").value(150));

        // 7a. Pantry-aware Chat (auto-injects user's MySQL pantry when client omits user_pantry)
        mockMvc.perform(post("/api/pantry")
                        .header("X-User-Id", "user-test-1")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(String.format("""
                                {"ingredient_id":"%s","quantity":"3 quả"}
                                """, ingredientId)))
                .andExpect(status().isCreated());

        when(aiServiceClient.sendChatMessage(
                anyString(),
                anyString(),
                anyString(),
                anyList(),
                argThat(pantry -> pantry != null && pantry.contains("Cà chua")),
                argThat(ctx -> ctx != null && ctx.containsKey("pantry_items"))
        )).thenReturn(new AiServiceClient.ChatAiReply(
                "Với **Cà chua** trong tủ lạnh, bạn có thể nấu **Canh cà chua** rất nhanh!",
                List.of(Map.of(
                        "id", recipeId,
                        "name", "Canh cà chua",
                        "cook_time_minutes", 15,
                        "matched_ingredients", List.of("Cà chua")
                ))
        ));

        MvcResult chatSessionRes = mockMvc.perform(post("/api/chat/sessions")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.id").isNotEmpty())
                .andReturn();

        String chatSessionId = objectMapper.readTree(chatSessionRes.getResponse().getContentAsString())
                .at("/data/id").asText();

        mockMvc.perform(post("/api/chat/sessions/" + chatSessionId + "/messages")
                        .header("X-User-Id", "user-test-1")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"content":"Gợi ý món từ tủ lạnh của tôi"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.user_message.role").value("user"))
                .andExpect(jsonPath("$.data.assistant_message.role").value("assistant"))
                .andExpect(jsonPath("$.data.assistant_message.suggested_recipes[0].name").value("Canh cà chua"))
                .andExpect(jsonPath("$.data.session.message_count").value(2));

        // 7b. Chat fallback when AI Service unavailable
        when(aiServiceClient.sendChatMessage(anyString(), anyString(), anyString(), anyList(), any(), any()))
                .thenThrow(new AiServiceException("Offline", 503));

        mockMvc.perform(post("/api/chat/sessions/" + chatSessionId + "/messages")
                        .header("X-User-Id", "user-test-1")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"content":"Tôi có cà chua nấu gì?"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.assistant_message.role").value("assistant"))
                .andExpect(jsonPath("$.data.session.message_count").value(4));
    }
}
