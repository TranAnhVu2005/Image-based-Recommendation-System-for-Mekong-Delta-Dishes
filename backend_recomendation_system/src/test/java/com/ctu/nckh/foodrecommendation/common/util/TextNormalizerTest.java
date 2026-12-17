package com.ctu.nckh.foodrecommendation.common.util;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class TextNormalizerTest {

    @Test
    void normalizeRemovesVietnameseAccentsAndExtraSpaces() {
        assertEquals("ca chua", TextNormalizer.normalize("  Cà   Chua  "));
        assertEquals("dau bap", TextNormalizer.normalize("Đậu Bắp"));
        assertEquals("", TextNormalizer.normalize(null));
    }

    @Test
    void ingredientSimilarityMatchesFlaskLogic() {
        assertEquals(1.0, TextNormalizer.ingredientSimilarity("Cà chua", "ca chua"));
        assertEquals(0.92, TextNormalizer.ingredientSimilarity("trứng", "Trứng gà"));
        assertTrue(TextNormalizer.ingredientSimilarity("thịt bò", "thịt bò thăn") >= 0.72);
        assertTrue(TextNormalizer.ingredientSimilarity("tôm", "cà rốt") < 0.72);
    }

    @Test
    void imageMagicByteValidatorDetectsValidAndInvalidImages() {
        byte[] jpeg = new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 0x00};
        byte[] png = new byte[]{(byte) 0x89, 'P', 'N', 'G', 0x0D, 0x0A, 0x1A, 0x0A};
        assertEquals("image/jpeg", ImageMagicByteValidator.validateAndDetectMimeType(jpeg, "test.jpg"));
        assertEquals("image/png", ImageMagicByteValidator.validateAndDetectMimeType(png, "test.png"));

        byte[] fake = "not-an-image".getBytes();
        assertThrows(RuntimeException.class, () -> ImageMagicByteValidator.validateAndDetectMimeType(fake, "fake.jpg"));
    }

    @Test
    void mediaUrlResolverGeneratesConsistentPlaceholder() {
        String url = MediaUrlResolver.resolveImageUrl("images/missing.jpg", "Canh chua", "http://127.0.0.1:5000", null);
        assertTrue(url.startsWith("https://picsum.photos/seed/"));
        assertEquals("https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=1200",
                MediaUrlResolver.resolveImageUrl(null, null, "http://127.0.0.1:5000", null));
    }
}
