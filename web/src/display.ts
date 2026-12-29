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
  return {
    key,
    model: guess?.[0],
    scale: calibrated
      ? Number(saved)
      : guess
        ? screen.width / guess[3]
        : 96 / 25.4,
    status: calibrated ? "已校准" : guess ? "自动估算" : "未校准",
  };
}
