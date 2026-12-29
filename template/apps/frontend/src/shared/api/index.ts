import { client } from "./generated/client.gen";

client.interceptors.response.use(async (response, _request, options) => {
  const empty = response.status === 204 || response.headers.get("Content-Length") === "0";
  if (response.ok && empty) {
    await options.responseValidator?.(undefined);
  }
  return response;
});

export {
  createExampleMutation,
  listExamplesOptions,
  listExamplesQueryKey,
} from "@/shared/api/generated/@tanstack/react-query.gen";
export { zExampleCreate } from "@/shared/api/generated/zod.gen";
export type { ExampleCreate } from "@/shared/api/generated";
