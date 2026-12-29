import { randomUUID } from "node:crypto";
import { expect, test } from "./setup";

test("confirms saving and shows the example after reload", async ({ page, examples }) => {
  const value = `Example ${randomUUID()}`;
  await examples.open();

  await examples.add(` ${value} `);

  await expect(examples.success).toBeVisible();
  await expect(examples.input).toHaveValue("");
  await expect(examples.saved(value)).toBeVisible();

  await page.reload();

  await expect(examples.saved(value)).toBeVisible();
});

test("confirms a save while the list refresh is pending", async ({ page, examples }) => {
  const existing = "Example saved.";
  await page.route("**/api/examples", (route) =>
    route.fulfill({
      json: { items: [{ id: 1, value: existing }], total: 1, limit: 10, offset: 0 },
    }),
  );
  await examples.open();
  await expect(examples.saved(existing)).toBeVisible();
  await expect(examples.success).toHaveCount(0);
  await page.route("**/api/examples", async (route) => {
    if (route.request().method() === "POST") {
      await route.continue();
    }
  });
  const refresh = page.waitForRequest(
    (request) => request.method() === "GET" && request.url().endsWith("/api/examples"),
  );

  await examples.add(`Example ${randomUUID()}`);
  await refresh;

  await expect(examples.success).toBeVisible();
  await expect(examples.input).toBeEditable();
  await expect(examples.input).toHaveValue("");
});

test("keeps the form available when the list response is empty", async ({ page, examples }) => {
  await page.route("**/api/examples", (route) => route.fulfill({ status: 204 }));

  await examples.open();

  await expect(page.getByRole("alert").getByRole("button")).toBeVisible();
  await expect(examples.input).toBeEditable();
});

for (const status of [503, 204]) {
  test(`preserves the draft when the save returns HTTP ${status}`, async ({ page, examples }) => {
    await page.route("**/api/examples", (route) =>
      route.request().method() === "POST" ? route.fulfill({ status }) : route.continue(),
    );
    await examples.open();

    await examples.add("Keep this draft");

    await expect(examples.failure).toBeVisible();
    await expect(examples.input).toHaveValue("Keep this draft");
  });
}
