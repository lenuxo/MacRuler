import { useLayoutEffect, useRef, useState } from "react";
import { profiles } from "./display";
export function Calibration({
  scale,
  model,
  apply,
  close,
}: {
  scale: number;
  model?: string;
  apply: (value: number | null) => void;
  close: () => void;
}) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [mode, setMode] = useState("card");
  const [card, setCard] = useState(scale * 85.6);
  const [max, setMax] = useState(668);
  useLayoutEffect(() => {
    const el = dialog.current!;
    el.showModal();
    const resize = () => {
      const limit = el.clientWidth - 52;
      setMax(limit);
      setCard((v) => Math.min(limit, Math.max(100, v)));
    };
    resize();
    window.addEventListener("resize", resize);
    return () => window.removeEventListener("resize", resize);
  }, []);
  return (
    <dialog ref={dialog} onCancel={close}>
      <form
        onSubmit={(e) => {
          e.preventDefault();
          const width = Number(new FormData(e.currentTarget).get("width"));
          apply(
            mode === "auto"
              ? null
              : mode === "card"
                ? card / 85.6
                : screen.width /
                  (mode === "width" ? width : profiles[Number(mode)][3]),
          );
        }}
      >
        <h2>校准屏幕</h2>
        <p>
          {screen.width} × {screen.height} · DPR {devicePixelRatio} ·{" "}
          {model ? model + "（推测）" : "未识别机型"}
        </p>
        <div className="method-select">
          <select
            aria-label="校准方式"
            value={mode}
            onChange={(e) => setMode(e.target.value)}
          >
            <option value="card">银行卡校准</option>
            <option value="width">输入屏幕发光区域宽度</option>
            <option value="auto">自动估算 · {model ?? "未识别机型"}</option>
            {profiles.map(([name], i) => (
              <option key={name} value={i}>
                {name}
              </option>
            ))}
          </select>
        </div>
        <section hidden={mode !== "card"}>
          <p>将标准银行卡长边对齐下方两条竖线，拖动滑块微调。</p>
          <div id="reference" style={{ width: card }}>
            85.60 mm
          </div>
          <input
            aria-label="银行卡宽度"
            type="range"
            min="100"
            max={max}
            step=".1"
            value={card}
            onChange={(e) => setCard(e.target.valueAsNumber)}
          />
        </section>
        <label hidden={mode !== "width"}>
          屏幕宽度 (mm){" "}
          <input
            name="width"
            required
            disabled={mode !== "width"}
            defaultValue={(screen.width / scale).toFixed(2)}
            type="number"
            min="100"
            max="3000"
            step="any"
          />
        </label>
        <p>
          选择机型或输入屏宽时，请使用 100%
          页面缩放。换屏或调整缩放后请重新核对。
        </p>
        <aside>
          <button type="button" onClick={close}>
            取消
          </button>
          <button className="active">应用</button>
        </aside>
      </form>
    </dialog>
  );
}
