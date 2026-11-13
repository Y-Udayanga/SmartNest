import type { AiGenerator, AiGeneratorInput } from "./generate_handler";
import {
  type FallbackOptions,
  type ListedModel,
  catalogModelsFromList,
  createFallbackGenerator,
} from "./model_fallback";
import { buildUserContent } from "./safety";

/** Subset of `@google/genai` used by this module. Tests pass a fake. */
export interface GenAiContentResponse {
  text?: string;
}

export interface GenAiModels {
  generateContent(params: {
    model: string;
    contents: string;
    config?: {
      systemInstruction?: string;
      temperature?: number;
      maxOutputTokens?: number;
    };
  }): Promise<GenAiContentResponse>;
  /** Lists models visible to this key. Omitted only in incomplete fakes. */
  list?: () => Promise<unknown>;
}

export interface GenAiLike {
  models: GenAiModels;
}

export interface GeminiGeneratorOptions extends Omit<FallbackOptions, "catalog" | "caller"> {}

/**
 * Binds an already constructed GenAI client.
 * The API key stays inside that client and is not read again here.
 * Generation walks the verified fallback chain.
 */
export function createGeminiGenerator(
  sdk: GenAiLike,
  options: GeminiGeneratorOptions = {},
): AiGenerator {
  return createFallbackGenerator({
    ...options,
    catalog: {
      async listGenerateContentModels() {
        if (typeof sdk.models.list !== "function") {
          throw Object.assign(new Error("catalog_unavailable"), { status: 503 });
        }
        return catalogModelsFromList(await sdk.models.list());
      },
    },
    caller: {
      async generate(model: string, input: AiGeneratorInput) {
        const response = await sdk.models.generateContent({
          model,
          contents: buildUserContent(input),
          config: {
            systemInstruction: input.systemInstruction,
            temperature: 0.7,
            maxOutputTokens: 1024,
          },
        });
        return typeof response.text === "string" ? response.text : "";
      },
    },
  });
}

export function listedModel(
  name: string,
  methods: readonly string[] = ["generateContent"],
): ListedModel {
  return { name, supportedActions: methods };
}

/**
 * Loads the supported Google GenAI Node SDK and passes the bound secret
 * only to its constructor. The coordinator adds `@google/genai` to the
 * functions package before deployment.
 */
export async function createGoogleGenAiGenerator(
  apiKey: string,
  options: GeminiGeneratorOptions = {},
): Promise<AiGenerator> {
  const trimmed = apiKey.trim();
  if (trimmed.length === 0) {
    throw new Error("missing_secret");
  }
  const specifier = "@google/genai";
  const loaded = (await import(specifier)) as {
    GoogleGenAI: new (options: { apiKey: string }) => GenAiLike;
  };
  const sdk = new loaded.GoogleGenAI({ apiKey: trimmed });
  return createGeminiGenerator(sdk, options);
}
