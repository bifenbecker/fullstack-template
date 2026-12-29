import type { QueryClient } from "@tanstack/react-query";
import { listExamplesQueryKey } from "@/shared/api";

export async function refreshExamples(client: QueryClient) {
  const queryKey = listExamplesQueryKey();
  await client.cancelQueries({ queryKey });
  await client.invalidateQueries({ queryKey });
}
