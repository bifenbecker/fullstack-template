import { Button } from "@base-ui/react/button";
import { useQuery } from "@tanstack/react-query";
import { useTranslation } from "react-i18next";
import { match } from "ts-pattern";
import { listExamplesOptions } from "@/shared/api";

export function RecentExamples() {
  const { t } = useTranslation();
  const query = useQuery(listExamplesOptions());

  return match(query)
    .with({ status: "pending" }, () => <output>{t("examples.loading")}</output>)
    .with({ status: "error" }, ({ refetch, isFetching }) => (
      <div role="alert">
        {t("examples.loadError")}{" "}
        <Button className="underline" disabled={isFetching} onClick={() => void refetch()}>
          {t("examples.retry")}
        </Button>
      </div>
    ))
    .with({ status: "success", data: { items: [] } }, () => <p>{t("examples.empty")}</p>)
    .with({ status: "success" }, ({ data }) => (
      <ul>
        {data.items.map(({ id, value }) => (
          <li
            className="flex items-baseline gap-6 border-b border-slate-300 py-4 wrap-anywhere"
            key={id}
          >
            <span className="min-w-[3ch] font-mono text-sm text-slate-600">#{id}</span>
            <bdi>{value}</bdi>
          </li>
        ))}
      </ul>
    ))
    .exhaustive();
}
