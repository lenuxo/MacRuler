import type { Translate } from "./language";
export const profiles = [
  ["MacBook Pro 14.2″", 1512, 982, 302.4],
  ["MacBook Pro 16.2″", 1728, 1117, 345.6],
  ["MacBook Air 13.6″", 1470, 956, (2560 * 25.4) / 224],
  ["MacBook Air 15.3″", 1710, 1107, (2880 * 25.4) / 224],
  ["MacBook Air / Pro 13.3″ Retina", 0, 0, (2560 * 25.4) / 227],
] as const;
export const signature = () =>
  [
    "MacRuler",
    screen.width,
    screen.height,
    devicePixelRatio,
    visualViewport?.scale ?? 1,
  ].join("/");
export function detect(saved?: number | null) {
  const key = signature();
  const guess =
    /Mac/.test(navigator.platform) && devicePixelRatio === 2
      ? profiles.find((p) => p[1] === screen.width && p[2] === screen.height)
      : undefined;
  if (saved === undefined) {
    try {
      saved = Number(localStorage.getItem(key));
    } catch {}
  }
  const calibrated = !!saved && saved > 0 && Number.isFinite(saved);
  const info = calibrated ? readCalibration(Number(saved)) : undefined;
  const detail = (t: Translate) =>
    info?.mode === "银行卡"
      ? t("银行卡 · 85.60 mm", "Bank card · 85.60 mm")
      : info?.mode === "自定义物品"
        ? t("物品 · ", "Object · ") + info.custom + " mm"
        : info?.method === "width"
          ? t("屏宽 · ", "Width · ") + info.width + " mm"
          : info
            ? profiles[Number(info.method)][0]
            : guess
              ? guess[0] + t("（推测）", " (estimated)")
              : "";
  return {
    detail,
    calibrated,
    key,
    model: guess?.[0],
    scale: calibrated
      ? Number(saved)
      : guess
        ? screen.width / guess[3]
        : 96 / 25.4,
    status: (t: Translate) =>
      calibrated
        ? t("已校准", "Calibrated")
        : guess
          ? t("自动估算", "Estimated")
          : t("未校准", "Not calibrated"),
  };
}

export function readCalibration(scale: number) {
  try {
    const v = JSON.parse(
      localStorage.getItem(signature() + "/calibration") ?? "null",
    );
    if (
      v?.scale === scale &&
      ["银行卡", "自定义物品", "屏幕参数"].includes(v.mode) &&
      (v.method === "width" ||
        profiles.some((_, i) => String(i) === v.method)) &&
      typeof v.custom === "string" &&
      typeof v.width === "string"
    )
      return v as {
        mode: string;
        method: string;
        custom: string;
        width: string;
        wide: boolean;
      };
  } catch {}
}
