import { useTranslation } from "react-i18next";
import { RecentExamples } from "@/entities/example";
import { CreateExampleForm } from "@/features/create-example";

export function Examples() {
  const { t } = useTranslation();

  return (
    <main className="mx-auto max-w-2xl px-5 py-[clamp(2rem,11vh,7rem)]">
      <h1 className="mb-8 text-[clamp(2.5rem,7vw,4rem)] leading-tight font-bold tracking-tighter">
        {t("examples.title")}
      </h1>
      <CreateExampleForm />
      <section aria-labelledby="saved">
        <h2 className="mt-12 mb-4 border-b-2 pb-3 text-xl font-bold tracking-tight" id="saved">
          {t("examples.recent")}
        </h2>
        <RecentExamples />
      </section>
    </main>
  );
}
