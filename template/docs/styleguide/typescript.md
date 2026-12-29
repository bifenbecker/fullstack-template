# TypeScript

- Check existing code and libraries before adding a new implementation.
- Make control flow explicit and keep nesting shallow.
- Do not add code comments. Keep JSDoc brief and focused on purpose.
- Use `useEffect` only to synchronize with an external system.

## Types

- Use `type` by default. Use `interface` for module augmentation or a chain of `extends` declarations.
- Keep naming consistent within a domain. Omit `I` prefixes and `T` suffixes.
- Use `unknown` for unverified input and narrow it with a type guard. Never use `any`.
- Reserve assertions for `as const`, validated values the compiler cannot narrow and known gaps in external types.
- Never silence a type error with `as any` or `as unknown as X`.

## State and transitions

Several boolean flags can describe contradictory states: a form could be both empty and submitted.
Give mutually exclusive states a single name and define the allowed transitions explicitly.
Use a `switch` or a lookup table to handle each state.

```ts
enum FormStatus {
  Empty = "empty",
  Submitted = "submitted",
}

function actionLabel(status: FormStatus): string {
  switch (status) {
    case FormStatus.Empty:
      return "Start";
    case FormStatus.Submitted:
      return "View";
  }
}
```

For a simple mapping, `Record` makes a missing entry a type error.

```ts
const actionLabels: Record<FormStatus, string> = {
  [FormStatus.Empty]: "Start",
  [FormStatus.Submitted]: "View",
};
```

## Missing values and optional fields

- Use `undefined` for missing values in local models and return types.
- Normalize `null` from an external API at the boundary when the contract treats it as missing.
- Use `?` for optional fields and props. A required `title: string | undefined` still requires the key.
- Use `?.` for optional access and `??` for defaults. `||` also replaces `0`, `false` and `""`.

```ts
type Props = { title?: string };
type Query = { page?: number };

function pageNumber(query?: Query): number {
  return query?.page ?? 1;
}
```

## Functions and control flow

- Use named exports. Reserve default exports for tools and frameworks that require them.
- Use arrow functions for callbacks and inline functions. Declare module helpers with `function`.
- Put guard clauses first so the main path stays flat.
- Use an options object for three or more arguments or any boolean flags.
- Give each function one job. A name that needs “and” often points to two responsibilities.
- Check long functions and large files for responsibilities that belong elsewhere.

```ts
type Form = { status: "new" | "sent"; title: string };

function draftTitle(form?: Form): string | undefined {
  if (!form) return;
  if (form.status !== "new") return;
  return form.title;
}
```

```ts
createColumn({ field: "status", sortable: true, filter: false, pinned: true });
```

## Immutability and data

- Treat arguments, props, state and API responses as immutable. Return new objects and arrays.
- Prefer `const`. Use `let` only for reassignment and never use `var`.
- Keep mutable singletons out of shared modules. Pass dependencies explicitly or move them to a lower layer.

## Asynchronous code

- Prefer `async` and `await` to chains of `.then()` calls.
- Await or return every promise. Use `void` only for intentional background work that handles its own errors.
- Start independent operations together with `Promise.all` to avoid request waterfalls.
- Await inside a loop only when the next operation depends on the previous one.
- Consult the `vercel-react-best-practices` skill for guidance on request scheduling.

## React and TSX

- Keep one main component per file. Small presentation helpers used only there may share the file.
- Extract a helper when another component needs it or the file becomes hard to read.
- Declare `type Props` and destructure props in the function signature. Avoid `React.FC`.
- Name callback props `onX` and local event handlers `handleX`.
- Compute derived values during rendering. Duplicating them in state requires unnecessary synchronization.
- Keep formatting and branching above `return` so the JSX shows the component structure.

```tsx
type Props = {
  id: string;
  firstName: string;
  lastName: string;
  onSelect: (id: string) => void;
};

export function Row({ id, firstName, lastName, onSelect }: Props) {
  const fullName = `${firstName} ${lastName}`;
  const handleClick = () => onSelect(id);
  return <button onClick={handleClick}>{fullName}</button>;
}
```

For two branches, use a conditional expression with an explicit fallback.
`items.length && <List />` renders `0` for an empty list.

```tsx
const content = items.length > 0 ? <List items={items} /> : null;
```

For several screen states, determine the state separately and select a renderer by name.
Use a stable identifier as the `key` on the element returned by `map`.
An array index changes meaning when items move, appear or disappear.

```tsx
import type { ReactNode } from "react";

type ViewState = "loading" | "error" | "empty" | "ready";
type Item = { id: string; name: string };

function Results({ state, items }: { state: ViewState; items: Item[] }) {
  const views: Record<ViewState, () => ReactNode> = {
    loading: () => <p>Loading…</p>,
    error: () => <p role="alert">Could not load items.</p>,
    empty: () => <p>No items.</p>,
    ready: () => <ul>{items.map((item) => <li key={item.id}>{item.name}</li>)}</ul>,
  };
  return views[state]();
}
```

## JSDoc

Summarize the purpose in one short English sentence. Let TypeScript describe the types.
Add a tag only if it conveys information the signature leaves out.

- `@param name` — meaning, constraints or units.
- `@default` — the default value of an optional field or prop.
- `@returns` — the meaning of a result when the name and type leave it unclear.
- `@throws` — the conditions that cause an exception.
- `@example` — a short, working example for a nontrivial API.
- `@typeParam name` — the role of a generic parameter.
- `@remarks` — essential constraints or side effects that do not fit in the summary.
- `{@link Target}` — an inline link to a symbol.
- `@deprecated` — the reason for deprecation and the replacement.
- `@see` — related code, documentation or a ticket.
