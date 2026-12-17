package com.ctu.nckh.foodrecommendation.common.util;

/**
 * Port 1-1 từ be_nckh/app/utils/ingredient_amount.py.
 */
public final class IngredientAmountFormatter {

    private IngredientAmountFormatter() {}

    public static String format(String quantity, String unit) {
        String q = quantity == null ? "" : quantity.trim();
        String u = unit == null ? "" : unit.trim();
        if (!q.isEmpty() && !u.isEmpty()) {
            return q + " " + u;
        }
        return !q.isEmpty() ? q : u;
    }

    public static String[] parseLegacyAmount(String amount) {
        String text = amount == null ? "" : amount.trim();
        if (text.isEmpty()) {
            return new String[]{"", ""};
        }
        String[] parts = text.split("\\s+", 2);
        if (parts.length == 1) {
            return new String[]{parts[0], ""};
        }
        return new String[]{parts[0], parts[1]};
    }
}
