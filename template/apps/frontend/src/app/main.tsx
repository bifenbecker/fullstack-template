import { createRoot } from "react-dom/client";
import { AppProviders } from "@/app/AppProviders";
import { i18n } from "@/app/i18n";
import { Examples } from "@/pages/examples";
import "@/app/style.css";

const root = document.getElementById("root");
if (root === null) {
  throw new Error("Missing root element");
}

document.documentElement.lang = i18n.resolvedLanguage ?? "en";
document.title = i18n.t("examples.title");

createRoot(root).render(
  <AppProviders>
    <Examples />
  </AppProviders>,
);
