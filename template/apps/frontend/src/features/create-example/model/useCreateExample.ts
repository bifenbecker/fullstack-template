import { useMutation, useQueryClient } from "@tanstack/react-query";
import { ResultAsync } from "neverthrow";
import { refreshExamples } from "@/entities/example";
import type { ExampleCreate } from "@/shared/api";
import { createExampleMutation } from "@/shared/api";

export function useCreateExample() {
  const client = useQueryClient();
  const { mutateAsync, status } = useMutation({
    ...createExampleMutation(),
    onSuccess: () => {
      void refreshExamples(client);
    },
  });

  const createExample = ResultAsync.fromThrowable((body: ExampleCreate) => mutateAsync({ body }));

  return { createExample, status };
}
