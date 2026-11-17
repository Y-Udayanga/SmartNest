import type { AiGenerator } from './generate_handler';
import type { GenAiLike } from './gemini_client';
import { REQUESTED_MODEL_ORDER } from './constants';
import { collectListedModels, createFallbackGenerator, normalizeModelId, type FallbackOptions } from './model_fallback';
import { buildUserContent } from './safety';

export const vertexModelId = (id: string) => id === 'gemini-3-flash' ? 'gemini-3-flash-preview' : id;

/** Vertex base-model metadata does not contain Developer API supportedActions. */
export function createVertexGenerator(sdk: GenAiLike, options: Omit<FallbackOptions, 'catalog'|'caller'> = {}): AiGenerator {
  const chain = REQUESTED_MODEL_ORDER.map(vertexModelId);
  let catalogue: Promise<string[]> | undefined;
  let refreshedAt = 0;
  return createFallbackGenerator({
    ...options, chain,
    catalog: { async listGenerateContentModels() {
      if (!catalogue || Date.now() - refreshedAt > 300_000) {
        refreshedAt = Date.now();
        catalogue = (async () => {
          if (!sdk.models.list) throw new Error('catalog_unavailable');
          const models = await collectListedModels(await sdk.models.list());
          return models.flatMap(model => model.name ? [normalizeModelId(model.name)] : []).filter(id => chain.includes(id));
        })();
      }
      try { return await catalogue; } catch (error) { catalogue = undefined; throw error; }
    }},
    caller: { async generate(model, input) {
      const response = await sdk.models.generateContent({model, contents: buildUserContent(input), config: {
        systemInstruction: input.systemInstruction, temperature: 0.7, maxOutputTokens: 2048,
      }});
      return response.text ?? '';
    }},
  });
}

export async function createGoogleVertexGenerator(project: string, options: Omit<FallbackOptions, 'catalog'|'caller'> = {}): Promise<AiGenerator> {
  const {GoogleGenAI} = await import('@google/genai');
  const sdk = new GoogleGenAI({vertexai: true, project, location: 'global', httpOptions: {timeout: 15_000}});
  return createVertexGenerator(sdk as GenAiLike, options);
}
