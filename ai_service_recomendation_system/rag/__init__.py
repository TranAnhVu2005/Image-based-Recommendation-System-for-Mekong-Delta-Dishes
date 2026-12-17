"""RAG package: FoodDatabase, HybridRetriever, unified LLMClient, RAGService, and ChatService."""

from .chat_service import ChatService, extract_ingredients_rule, get_chat_service, reset_chat_service
from .food_db import (
    FoodDatabase,
    filter_recipe_list,
    get_food_database,
    normalize_external_recipes,
    remove_accents,
)
from .llm_client import LLMClient, LLMUnavailableError, get_llm_client, reset_llm_client
from .prompt_builder import SYSTEM_PROMPT, build_recipe_suggestion_prompt
from .retriever import SYNONYMS, HybridRetriever, are_synonyms
from .service import RAGService, get_rag_service, reset_rag_service

__all__ = [
    "FoodDatabase",
    "get_food_database",
    "normalize_external_recipes",
    "filter_recipe_list",
    "remove_accents",
    "HybridRetriever",
    "SYNONYMS",
    "are_synonyms",
    "SYSTEM_PROMPT",
    "build_recipe_suggestion_prompt",
    "LLMClient",
    "LLMUnavailableError",
    "get_llm_client",
    "reset_llm_client",
    "RAGService",
    "get_rag_service",
    "reset_rag_service",
    "ChatService",
    "extract_ingredients_rule",
    "get_chat_service",
    "reset_chat_service",
]
