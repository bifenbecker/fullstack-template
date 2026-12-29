import { fireEvent, screen } from "@testing-library/react";
import { renderWithProviders } from "@tests/render";
import { expect, test } from "vitest";
import { CreateExampleForm } from "@/features/create-example";

test("shows an inline error when submitting an empty example", async () => {
  renderWithProviders(<CreateExampleForm />);

  fireEvent.click(screen.getByRole("button", { name: "Add example" }));

  expect(await screen.findByRole("alert")).toHaveProperty("textContent", "Enter a nonblank value.");
});
