import type { Page } from "@playwright/test";

export class ExamplesPage {
  private readonly page: Page;
  readonly input;
  private readonly submit;
  readonly success;
  readonly failure;

  constructor(page: Page) {
    this.page = page;
    const form = page.getByTestId("create-example-form");
    this.input = form.getByRole("textbox");
    this.submit = form.getByRole("button");
    this.success = page.getByTestId("example-saved");
    this.failure = page.getByTestId("example-save-error");
  }

  open() {
    return this.page.goto("/");
  }

  saved(value: string) {
    return this.page.getByRole("listitem").getByText(value, { exact: true });
  }

  async add(value: string) {
    await this.input.fill(value);
    await this.submit.click();
  }
}
