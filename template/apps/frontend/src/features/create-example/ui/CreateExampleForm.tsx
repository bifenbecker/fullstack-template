import { Button } from "@base-ui/react/button";
import { Field } from "@base-ui/react/field";
import { zodResolver } from "@hookform/resolvers/zod";
import { Plus } from "lucide-react";
import { useForm } from "react-hook-form";
import { useTranslation } from "react-i18next";
import { toast } from "sonner";
import { match } from "ts-pattern";
import { createExampleSchema } from "../model/schema";
import { useCreateExample } from "../model/useCreateExample";

export function CreateExampleForm() {
  const { t } = useTranslation();
  const { createExample, status } = useCreateExample();
  const {
    register,
    handleSubmit,
    reset,
    formState: { errors },
  } = useForm({
    defaultValues: { value: "" },
    resolver: zodResolver(createExampleSchema, {
      error: (issue) => {
        if (issue.code === "too_small") {
          return t("examples.required");
        }
        if (issue.code === "too_big") {
          return t("examples.tooLong", { max: issue.maximum });
        }
        return t("examples.invalid");
      },
    }),
  });

  function handleSuccess() {
    reset();
    toast.success(t("examples.saved"), { testId: "example-saved" });
  }

  function handleError() {
    toast.error(t("examples.saveError"), { testId: "example-save-error" });
  }

  const submit = handleSubmit((body) => createExample(body).match(handleSuccess, handleError));
  const label = match(status)
    .with("pending", () => t("examples.adding"))
    .with("idle", "success", "error", () => t("examples.add"))
    .exhaustive();

  return (
    <form data-testid="create-example-form" noValidate onSubmit={(event) => void submit(event)}>
      <Field.Root invalid={Boolean(errors.value)}>
        <Field.Label className="font-semibold">{t("examples.label")}</Field.Label>
        <div className="mt-2 flex flex-wrap gap-3">
          <Field.Control
            required
            readOnly={status === "pending"}
            className="min-h-12 min-w-0 grow basis-64 rounded-lg border border-slate-500 bg-white px-4"
            {...register("value")}
          />
          <Button
            type="submit"
            disabled={status === "pending"}
            className="inline-flex min-h-12 cursor-pointer items-center justify-center gap-1.5 rounded-lg bg-brand px-4 font-semibold text-white enabled:hover:bg-brand-hover disabled:cursor-not-allowed disabled:bg-slate-600"
          >
            <Plus aria-hidden="true" size={18} />
            {label}
          </Button>
        </div>
        <Field.Error
          match={Boolean(errors.value)}
          role="alert"
          className="mt-2 text-sm text-red-800"
        >
          {errors.value?.message}
        </Field.Error>
      </Field.Root>
    </form>
  );
}
