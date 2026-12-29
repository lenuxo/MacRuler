import { useEffect, useState } from "react";

export type Translate = (zh: string, en: string) => string;

function preferredLanguage() {
  try {
    const saved = localStorage.getItem("MacRuler/language");
    if (saved === "zh-CN" || saved === "en") return saved;
  } catch {}
  return /^zh(-|$)/i.test(navigator.language) ? "zh-CN" : "en";
}

export function useLanguage() {
  const [language, setLanguage] = useState(preferredLanguage);
  const t: Translate = (zh, en) => (language === "zh-CN" ? zh : en);
  useEffect(() => {
    document.documentElement.lang = language;
    document.title =
      language === "zh-CN" ? "MacRuler · 屏幕尺" : "MacRuler · Screen Ruler";
  }, [language]);
  function toggleLanguage() {
    const next = language === "zh-CN" ? "en" : "zh-CN";
    setLanguage(next);
    try {
      localStorage.setItem("MacRuler/language", next);
    } catch {}
  }
  return { t, toggleLanguage };
}
