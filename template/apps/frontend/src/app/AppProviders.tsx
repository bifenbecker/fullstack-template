import { QueryClientProvider } from "@tanstack/react-query";
import type { PropsWithChildren } from "react";
import { StrictMode, useState } from "react";
import { ErrorBoundary } from "react-error-boundary";
import { I18nextProvider } from "react-i18next";
import { Toaster } from "sonner";
import { i18n } from "@/app/i18n";
import { createQueryClient } from "@/app/queryClient";

export function AppProviders({ children }: PropsWithChildren) {
  const [client] = useState(createQueryClient);
  return (
    <StrictMode>
      <I18nextProvider i18n={i18n}>
        <ErrorBoundary fallback={<p role="alert">{i18n.t("unexpectedError")}</p>}>
          <QueryClientProvider client={client}>
            {children}
            <Toaster />
          </QueryClientProvider>
        </ErrorBoundary>
      </I18nextProvider>
    </StrictMode>
  );
}
