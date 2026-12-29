import type { Translate } from "./language";
import { useLayoutEffect, useRef, useState } from "react";
import { signature, profiles, readCalibration } from "./display";
export function Calibration({
  t,
  scale,
  model,
  detail,
  apply,
  close,
}: {
  t: Translate;
  scale: number;
  model?: string;
  detail: string;
  apply: (value: number | null) => void;
  close: () => void;
}) {
  const dialog = useRef<HTMLDialogElement>(null);
  const board = useRef<HTMLDivElement>(null);
  const [saved] = useState(
    () =>
      readCalibration(scale) ?? {
        mode: "银行卡",
        method: "width",
        custom: "100",
        width: (screen.width / scale).toFixed(2),
        wide: false,
      },
  );
  const [mode, setMode] = useState(saved.mode);
  const [method, setMethod] = useState(saved.method);
  const [custom, setCustom] = useState(saved.custom);
  const [width, setWidth] = useState(saved.width);
  const [max, setMax] = useState(600);
  const [wide, setWide] = useState(saved.wide);
  const [pixels, setPixels] = useState(
    scale * (saved.mode === "自定义物品" ? Number(saved.custom) : 85.6),
  );
  const physical = mode !== "屏幕参数";
  const card = mode === "银行卡";
  const mm = card ? 85.6 : Number(custom);
  const span = Math.min(max, Math.max(10, pixels));
  const valid = !physical || (mm >= 0.1 && mm <= 3000);
  function adjust(value: number) {
    setPixels(Math.max(10, Math.min(max, value)));
  }
  useLayoutEffect(() => {
    dialog.current!.showModal();
  }, []);
  useLayoutEffect(() => {
    const el = board.current;
    if (!el) return;
    const resize = () => setMax(el.clientWidth - 48);
    resize();
    const observer = new ResizeObserver(resize);
    observer.observe(el);
    return () => observer.disconnect();
  }, [physical]);
  return (
    <dialog
      ref={dialog}
      className={wide && physical ? "wide" : ""}
      aria-labelledby="cal-title"
      onCancel={close}
    >
      <form
        onSubmit={(e) => {
          e.preventDefault();
          if (!valid) return;
          const value = physical
            ? span / mm
            : method === "auto"
              ? null
              : screen.width /
                (method === "width"
                  ? Number(width)
                  : profiles[Number(method)][3]);
          const key = signature() + "/calibration";
          try {
            if (value === null) localStorage.removeItem(key);
            else
              localStorage.setItem(
                key,
                JSON.stringify({
                  scale: value,
                  mode,
                  method: physical ? "width" : method,
                  custom,
                  width: physical ? (screen.width / value).toFixed(2) : width,
                  wide,
                }),
              );
          } catch {}
          apply(value);
        }}
      >
        <div className="cal-heading">
          <div>
            <h2 id="cal-title">{t("校准屏幕", "Calibrate display")}</h2>
            <p>
              {detail && detail + "　·　"}
              {screen.width} × {screen.height}　·　DPR {devicePixelRatio}
            </p>
          </div>
          <button type="button" aria-label={t("关闭", "Close")} onClick={close}>
            ×
          </button>
        </div>
        <div
          className="methods"
          role="group"
          aria-label={t("校准方式", "Calibration method")}
        >
          {["银行卡", "自定义物品", "屏幕参数"].map((name, i) => (
            <button
              key={name}
              type="button"
              aria-pressed={mode === name}
              onClick={() => {
                if (mode === name) return;
                setMode(name);
                setPixels(scale * (i === 0 ? 85.6 : Number(custom)));
              }}
            >
              <svg viewBox="0 0 24 24" aria-hidden="true">
                <path
                  d={
                    [
                      "M3 5h18v14H3zM3 10h18M6 15h4",
                      "M2 7h20v10H2zM6 7v5m4-5v3m4-3v5m4-5v3",
                      "M2 4h20v13H2zM12 17v4m-4 0h8",
                    ][i]
                  }
                />
              </svg>
              {t(name, ["Bank card", "Custom object", "Display"][i])}
            </button>
          ))}
        </div>
        {physical ? (
          <section>
            <div className="cal-row">
              {card ? (
                <b>
                  {t(
                    "标准银行卡长边　85.60 mm",
                    "Bank card long edge \u00b7 85.60 mm",
                  )}
                </b>
              ) : (
                <label>
                  {t("物品实际长度", "Object length")}{" "}
                  <input
                    type="number"
                    aria-label={t("物品实际长度", "Object length")}
                    required
                    min=".1"
                    max="3000"
                    step="any"
                    value={custom}
                    onChange={(e) => {
                      setCustom(e.target.value);
                      setPixels(scale * Number(e.target.value));
                    }}
                  />{" "}
                  mm
                </label>
              )}
              <button
                className="expand"
                aria-expanded={wide}
                type="button"
                onClick={() => setWide(!wide)}
              >
                {wide ? t("收起", "Collapse") : t("展开对齐区", "Expand")}{" "}
                <svg
                  width="18"
                  height="18"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.8"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  aria-hidden="true"
                >
                  <path
                    d={
                      wide
                        ? "M9 5v14M15 5v14M1 12h7m-4-4 4 4-4 4m19-4h-7m4-4-4 4 4 4"
                        : "M2 5v14M22 5v14M5 12h14M9 8l-4 4 4 4m6-8 4 4-4 4"
                    }
                  />
                </svg>
              </button>
            </div>
            <p>
              {t(
                "将左端对准起点，拖动橙色手柄，让右侧竖线与另一端重合。",
                "Align the left edge with Start, then drag the orange handle to the right edge.",
              )}
            </p>
            <div ref={board} className="board">
              <div id="reference" style={{ width: span }}>
                <span>{t("起点", "Start")}</span>
                <div
                  className="end"
                  aria-hidden="true"
                  onPointerDown={(e) =>
                    e.currentTarget.setPointerCapture(e.pointerId)
                  }
                  onPointerMove={(e) => {
                    if (e.currentTarget.hasPointerCapture(e.pointerId))
                      adjust(
                        e.clientX -
                          board.current!.getBoundingClientRect().left -
                          24,
                      );
                  }}
                >
                  <svg
                    width="8"
                    height="14"
                    style={{ verticalAlign: "middle" }}
                  >
                    <path stroke="white" strokeWidth="2" d="M2 0v14M6 0v14" />
                  </svg>
                </div>
              </div>
            </div>
            <div className="fine">
              <button
                type="button"
                aria-label={t("缩短 1 像素", "Shorten by 1 pixel")}
                onClick={() => adjust(span - 1)}
              >
                −
              </button>
              <input
                type="range"
                aria-label={t("对齐长度", "Reference length")}
                min="10"
                max={max}
                step="0.1"
                value={span}
                onChange={(e) => adjust(e.target.valueAsNumber)}
              />
              <button
                type="button"
                aria-label={t("加长 1 像素", "Extend by 1 pixel")}
                onClick={() => adjust(span + 1)}
              >
                +
              </button>
            </div>
            <p className="tip">
              {!valid
                ? t(
                    "请输入 0.1 至 3000 mm 之间的长度。",
                    "Enter a length from 0.1 to 3000 mm.",
                  )
                : span === max
                  ? wide
                    ? t(
                        "已达最大宽度。若仍无法对齐，请换用较短的物品。",
                        "Maximum width reached. Try a shorter object if needed.",
                      )
                    : t(
                        "已达当前宽度上限，可展开对齐区继续调整。",
                        "Expand the alignment area for more room.",
                      )
                  : t(
                      "点击 − / + 微调 1 像素，或选中滑块后用方向键精调。",
                      "Use \u2212 / + for 1-pixel steps or the arrow keys on the slider for finer adjustments.",
                    )}
            </p>
          </section>
        ) : (
          <section>
            <b>{t("选择屏幕规格", "Choose a display")}</b>
            <p>
              {t(
                "请先将网页缩放设为 100%。手动测量时，只量屏幕发光区域，不含边框。",
                "Set page zoom to 100%. Measure only the lit area, excluding the bezel.",
              )}
            </p>
            <div className="method-select">
              <select
                aria-label={t("屏幕规格", "Display profile")}
                value={method}
                onChange={(e) => setMethod(e.target.value)}
              >
                <option value="width">
                  {t("输入屏幕宽度", "Enter display width")}
                </option>
                <option value="auto">
                  {t("恢复自动估算", "Restore automatic estimate")} ·{" "}
                  {model ?? t("未识别机型", "Unknown model")}
                </option>
                {profiles.map(([name], i) => (
                  <option key={name} value={i}>
                    {name}
                  </option>
                ))}
              </select>
            </div>
            {method === "width" && (
              <label>
                {t("屏幕宽度", "Display width")}{" "}
                <input
                  type="number"
                  min="100"
                  max="3000"
                  required
                  step="any"
                  value={width}
                  onChange={(e) => setWidth(e.target.value)}
                />{" "}
                mm
              </label>
            )}
            {method === "auto" && (
              <p>
                {t(
                  "应用后将清除当前屏幕的校准记录。",
                  "This will clear the calibration for this display.",
                )}
              </p>
            )}
          </section>
        )}
        <aside>
          <p>
            {t(
              "换屏或调整缩放后，请重新核对。",
              "Check again after changing displays or zoom.",
            )}
          </p>
          <button type="button" onClick={close}>
            {t("取消", "Cancel")}
          </button>
          <button className="active" disabled={!valid}>
            {!physical && method === "auto"
              ? t("恢复估算", "Use estimate")
              : t("应用校准", "Apply calibration")}
          </button>
        </aside>
      </form>
    </dialog>
  );
}
