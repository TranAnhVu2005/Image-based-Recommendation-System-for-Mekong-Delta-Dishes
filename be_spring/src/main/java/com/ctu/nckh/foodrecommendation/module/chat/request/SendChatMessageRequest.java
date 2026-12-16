package com.ctu.nckh.foodrecommendation.module.chat.request;

import lombok.Data;

import java.util.List;

@Data
public class SendChatMessageRequest {
    private String content;
    private List<String> userPantry;
}
