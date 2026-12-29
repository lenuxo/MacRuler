import { useLayoutEffect, useRef, useState } from "react";
import { signature, profiles, readCalibration } from "./display";
export function Calibration({
  scale,
  model,
  detail,
  apply,
  close,
}: {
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
            <h2 id="cal-title">校准屏幕</h2>
            <p>
              {detail && detail + "　·　"}
              {screen.width} × {screen.height}　·　DPR {devicePixelRatio}
            </p>
          </div>
          <button type="button" aria-label="关闭" onClick={close}>
            ×
          </button>
        </div>
        <div className="methods" role="group" aria-label="校准方式">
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
              {name}
            </button>
          ))}
        </div>
        {physical ? (
          <section>
            <div className="cal-row">
              {card ? (
                <b>标准银行卡长边　85.60 mm</b>
              ) : (
                <label>
                  物品实际长度{" "}
                  <input
                    type="number"
                    aria-label="物品实际长度"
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
                {wide ? "收起" : "展开对齐区"}{" "}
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
              将{card ? "银行卡" : "物品"}
              左端对准起点，拖动橙色手柄，让右侧竖线与另一端重合。
            </p>
            <div ref={board} className="board">
              <div id="reference" style={{ width: span }}>
                <span>起点</span>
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
                aria-label="缩短 1 像素"
                onClick={() => adjust(span - 1)}
              >
                −
              </button>
              <input
                type="range"
                aria-label="对齐长度"
                min="10"
                max={max}
                step="0.1"
                value={span}
                onChange={(e) => adjust(e.target.valueAsNumber)}
              />
              <button
                type="button"
                aria-label="加长 1 像素"
                onClick={() => adjust(span + 1)}
              >
                +
              </button>
            </div>
            <p className="tip">
              {!valid
                ? "请输入 0.1 至 3000 mm 之间的长度。"
                : span === max
                  ? wide
                    ? "已达最大宽度。若仍无法对齐，请换用较短的物品。"
                    : "已达当前宽度上限，可展开对齐区继续调整。"
                  : "点击 − / + 微调 1 像素，或选中滑块后用方向键精调。"}
            </p>
          </section>
        ) : (
          <section>
            <b>选择屏幕规格</b>
            <p>
              请先将网页缩放设为 100%。手动测量时，只量屏幕发光区域，不含边框。
            </p>
            <div className="method-select">
              <select
                aria-label="屏幕规格"
                value={method}
                onChange={(e) => setMethod(e.target.value)}
              >
                <option value="width">输入屏幕宽度</option>
                <option value="auto">
                  恢复自动估算 · {model ?? "未识别机型"}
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
                屏幕宽度{" "}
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
            {method === "auto" && <p>应用后将清除当前屏幕的校准记录。</p>}
          </section>
        )}
        <aside>
          <p>换屏或调整缩放后，请重新核对。</p>
          <button type="button" onClick={close}>
            取消
          </button>
          <button className="active" disabled={!valid}>
            {!physical && method === "auto" ? "恢复估算" : "应用校准"}
          </button>
        </aside>
      </form>
    </dialog>
  );
}
