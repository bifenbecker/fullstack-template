import { expect, test } from "vitest";
import { createExampleSchema } from "@/features/create-example/model/schema";

test.each([1, 120])("accepts %i characters after trimming", (length) => {
  const value = "x".repeat(length);

  const result = createExampleSchema.parse({ value: ` ${value} ` });

  expect(result).toEqual({ value });
});

test.each(["   ", "x".repeat(121)])("rejects blank or oversized input (#%#)", (value) => {
  const result = createExampleSchema.safeParse({ value });

  expect(result.success).toBe(false);
});
