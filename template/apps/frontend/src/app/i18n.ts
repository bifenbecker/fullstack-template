import { createInstance } from "i18next";

const en = {
  unexpectedError: "Something went wrong. Reload the page to try again.",
  examples: {
    title: "Examples",
    recent: "Recent examples",
    loading: "Loading examples…",
    empty: "No examples yet.",
    loadError: "Could not load examples.",
    retry: "Try again",
    label: "New example",
    add: "Add example",
    adding: "Adding…",
    saved: "Example saved.",
    saveError: "Could not save your example. Try again.",
    required: "Enter a nonblank value.",
    tooLong: "Use {{max}} characters or fewer.",
    invalid: "Remove null characters.",
  },
};

const ru: typeof en = {
  unexpectedError: "Что-то пошло не так. Обновите страницу.",
  examples: {
    title: "Примеры",
    recent: "Последние примеры",
    loading: "Загружаем примеры…",
    empty: "Примеров пока нет.",
    loadError: "Не удалось загрузить примеры.",
    retry: "Повторить",
    label: "Новый пример",
    add: "Добавить пример",
    adding: "Добавляем…",
    saved: "Пример сохранён.",
    saveError: "Не удалось сохранить пример. Попробуйте ещё раз.",
    required: "Введите значение, состоящее не только из пробелов.",
    tooLong: "Максимальное количество символов: {{max}}.",
    invalid: "Удалите нулевые символы.",
  },
};

export const i18n = createInstance();
await i18n.init({
  lng: navigator.language,
  fallbackLng: "en",
  resources: { en: { translation: en }, ru: { translation: ru } },
  interpolation: { escapeValue: false },
});
