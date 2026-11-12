import type { AiGenerator, AiGeneratorInput } from "./generate_handler";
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
}

export interface GenAiLike {
  models: GenAiModels;
}

/**
 * Binds an already constructed GenAI client.
 * The API key stays inside that client and is not read again here.
 */
export function createGeminiGenerator(sdk: GenAiLike): AiGenerator {
  return {
    async generate(input: AiGeneratorInput) {
      const response = await sdk.models.generateContent({
        model: input.model,
        contents: buildUserContent(input),
        config: {
          systemInstruction: input.systemInstruction,
          temperature: 0.7,
          maxOutputTokens: 1024,
        },
      });
      const text = typeof response.text === "string" ? response.text : "";
      return { modelUsed: input.model, output: text };
    },
  };
}

/**
 * Loads the supported Google GenAI Node SDK and passes the bound secret
 * only to its constructor. The coordinator adds `@google/genai` to the
 * functions package before deployment.
 */
export async function createGoogleGenAiGenerator(apiKey: string): Promise<AiGenerator> {
  const trimmed = apiKey.trim();
  if (trimmed.length === 0) {
    throw new Error("missing_secret");
  }
  const specifier = "@google/genai";
  const loaded = (await import(specifier)) as {
    GoogleGenAI: new (options: { apiKey: string }) => GenAiLike;
  };
  const sdk = new loaded.GoogleGenAI({ apiKey: trimmed });
  return createGeminiGenerator(sdk);
}
