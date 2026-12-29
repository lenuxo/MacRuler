import { useLanguage } from "./language";
import { useEffect, useState, useRef, memo, type PointerEvent } from "react";
import { createRoot } from "react-dom/client";
import { detect, signature } from "./display";
import { Calibration } from "./Calibration";
import "./style.css";

const Marks = memo(function Marks({
  scale,
  length,
  inches,
}: {
  scale: number;
  length: number;
  inches: boolean;
}) {
  const divisions = inches ? 16 : 10;
  const step = scale * (inches ? 25.4 / 16 : 1);
  const stride = Math.max(1, Math.ceil(31 / (step * divisions)));
  let path = "";
  const labels = [];
  const tickStride =
    step >= 1 ? 1 : step * divisions >= 1 ? divisions : divisions * stride;
  for (let i = 0; i * step <= length + 0.001; i += tickStride) {
    const left = 24 + i * step;
    const height =
      i % divisions === 0
        ? 32
        : i % (divisions / 2) === 0
          ? 23
          : inches && i % 4 === 0
            ? 17
            : 11;
    path += "M" + left + " 0v" + height;
    if (i % (divisions * stride) === 0)
      labels.push(
        <text key={i} x={left} y={56}>
          {inches ? i / 16 : i}
        </text>,
      );
  }
  return (
    <g id="marks">
      <path stroke="currentColor" d={path} />
      <g fill="currentColor" textAnchor="middle">
        {labels}
      </g>
    </g>
  );
});
const clamp = (n: number, a: number, b: number) => Math.max(a, Math.min(b, n));
function initial() {
  const length = Math.max(230, Math.min(innerWidth * 0.8, 1050) - 48);
  return {
    x: innerWidth / 2,
    y: Math.round(innerHeight * 0.48),
    length,
    offset: length * 0.6,
    angle: 0,
  };
}
function restore(key: string) {
  const fallback = { r: initial(), inches: false, showGuides: true };
  try {
    const data = JSON.parse(localStorage.getItem(key + "/ruler") ?? "null");
    const r = data?.r;
    if (
      !r ||
      ![r.x, r.y, r.length, r.offset, r.angle].every(Number.isFinite) ||
      r.length < 230 ||
      r.length > 50000 ||
      r.offset < 0 ||
      r.offset > r.length
    )
      return fallback;
    const same = data.w === innerWidth && data.h === innerHeight;
    if (!same && data.showGuides) return { ...fallback, inches: !!data.inches };
    return {
      r: {
        ...r,
        x: clamp(r.x, 0, innerWidth),
        y: clamp(r.y, 0, innerHeight),
      } as ReturnType<typeof initial>,
      inches: !!data.inches,
      showGuides: !!data.showGuides,
    };
  } catch {
    return fallback;
  }
}
type Drag = ReturnType<typeof initial> & {
  type?: string;
  id: number;
  px: number;
  py: number;
  pivotX: number;
  pivotY: number;
  snapped: boolean;
  leavingAxis: boolean;
};
const bearing = (e: PointerEvent, x: number, y: number) =>
  (Math.atan2(e.clientY - y, e.clientX - x) * 180) / Math.PI;
function GuideArrow() {
  return (
    <svg aria-hidden="true" viewBox="0 0 52 44">
      <path d="M49 40 Q10 40 8 4 M2 14 L8 4 L16 13" />
    </svg>
  );
}
function App() {
  const { t, toggleLanguage } = useLanguage();
  const [display, setDisplay] = useState(() => detect());
  const { scale, model, status, key } = display;
  const [open, setOpen] = useState(false);
  const [saved] = useState(() => restore(key));
  const [inches, setInches] = useState(saved.inches);
  const [r, set] = useState(saved.r);
  const { x, y, offset, length, angle } = r;
  const mm = offset / scale;
  const [showGuides, setShowGuides] = useState(saved.showGuides);
  const [rotation, setRotation] = useState<"free" | "snapped" | null>(null);
  const drag = useRef<Drag | null>(null);
  useEffect(() => {
    if (drag.current) return;
    try {
      localStorage.setItem(
        key + "/ruler",
        JSON.stringify({
          r,
          inches,
          showGuides,
          w: innerWidth,
          h: innerHeight,
        }),
      );
    } catch {}
  }, [key, r, inches, showGuides]);
  function reset() {
    drag.current = null;
    setRotation(null);
    setShowGuides(true);
    set(initial());
  }
  useEffect(() => {
    const check = () => {
      if (signature() !== key) {
        const next = detect();
        const state = restore(next.key);
        drag.current = null;
        setRotation(null);
        setDisplay(next);
        setOpen(false);
        set(state.r);
        setInches(state.inches);
        setShowGuides(state.showGuides);
      }
    };
    const resize = () => {
      check();
      set((v) => ({
        ...v,
        x: Math.min(v.x, innerWidth),
        y: Math.min(v.y, innerHeight),
      }));
    };
    window.addEventListener("resize", resize);
    const timer = setInterval(check, 1000);
    return () => {
      clearInterval(timer);
      window.removeEventListener("resize", resize);
    };
  }, [key]);
  function apply(value: number | null) {
    try {
      if (value === null) localStorage.removeItem(key);
      else localStorage.setItem(key, String(value));
    } catch {}
    setDisplay(detect(value));
    setOpen(false);
  }
  function rotate(toggle = false) {
    setShowGuides(false);
    const angle = toggle
      ? Math.round(r.angle / 90) % 2
        ? 0
        : 90
      : (Math.round(r.angle / 90) * 90 + 90) % 360;
    const length = Math.min(
      r.length,
      Math.max(230, angle % 180 ? innerHeight - 230 : innerWidth - 60),
    );
    set({ ...initial(), angle, length, offset: Math.min(length, offset) });
  }
  function endDrag(e: PointerEvent) {
    if (drag.current?.id !== e.pointerId) return;
    drag.current = null;
    setRotation(null);
    set((v) => ({ ...v }));
  }
  function down(e: PointerEvent<HTMLElement>) {
    if (drag.current || e.button !== 0) return;
    const element = e.target as Element;
    if (element.closest("button")) return;
    const target = element.closest("#ticks,#marker,.turn,#size");
    const turning = target?.classList.contains("turn");
    const opposite =
      turning && target
        ? e.currentTarget
            .querySelector(".turn:not(#" + target.id + ")")
            ?.getBoundingClientRect()
        : null;

    drag.current = {
      ...r,
      id: e.pointerId,
      type: turning ? "turn" : target?.id,
      px: e.clientX,
      py: e.clientY,
      pivotX: opposite ? opposite.left + opposite.width / 2 : x,
      pivotY: opposite ? opposite.top + opposite.height / 2 : y,
      snapped: false,
      leavingAxis: Math.abs(angle - Math.round(angle / 90) * 90) <= 3,
    };
    const handle = turning && target ? target : e.currentTarget;
    handle.setPointerCapture(e.pointerId);
    if (!turning) move(e);
  }
  function move(e: PointerEvent) {
    const d = drag.current;
    if (!d || d.id !== e.pointerId) return;
    const dx = e.clientX - d.px,
      dy = e.clientY - d.py;
    const c = Math.cos((angle * Math.PI) / 180),
      s = Math.sin((angle * Math.PI) / 180);
    const delta = dx * c + dy * s;
    if ((dx || dy) && d.type !== "ticks" && d.type !== "marker")
      setShowGuides(false);
    switch (d.type) {
      case "marker":
        return set({ ...r, offset: clamp(d.offset + delta, 0, length) });
      case "ticks":
        return set({
          ...r,
          offset: clamp(
            (e.clientX - x) * c + (e.clientY - y) * s + length / 2,
            0,
            length,
          ),
        });
      case "turn": {
        // Rotate the center around the opposite endpoint, preserving the grab offset.
        const { pivotX, pivotY } = d;
        const start =
          (Math.atan2(d.py - pivotY, d.px - pivotX) * 180) / Math.PI;
        const raw = d.angle + bearing(e, pivotX, pivotY) - start;
        const nearest = Math.round(raw / 90) * 90;
        if (Math.abs(raw - Math.round(d.angle / 90) * 90) > 3)
          d.leavingAxis = false;
        d.snapped =
          !d.leavingAxis && Math.abs(raw - nearest) <= (d.snapped ? 5 : 3);
        setRotation(d.snapped ? "snapped" : "free");
        const angle = ((d.snapped ? nearest : raw) + 720) % 360;
        const radians = ((angle - d.angle) * Math.PI) / 180;
        const cos = Math.cos(radians),
          sin = Math.sin(radians);
        const vx = d.x - pivotX,
          vy = d.y - pivotY;
        return set({
          ...r,
          angle,
          x: pivotX + vx * cos - vy * sin,
          y: pivotY + vx * sin + vy * cos,
        });
      }
      case "size": {
        const length = clamp(
          d.length + delta,
          230,
          Math.hypot(innerWidth, innerHeight),
        );
        return set({
          ...r,
          length,
          x: d.x + (c * (length - d.length)) / 2,
          y: d.y + (s * (length - d.length)) / 2,
          offset: Math.min(d.offset, length),
        });
      }
      default:
        set({
          ...r,
          x: clamp(d.x + dx, 0, innerWidth),
          y: clamp(d.y + dy, 0, innerHeight),
        });
    }
  }
  return (
    <>
      <header>
        <div>
          <strong>
            <img
              src={import.meta.env.BASE_URL + "MacRuler.png"}
              alt=""
              width="32"
              height="32"
            />
            MacRuler
          </strong>
        </div>
        <button
          id="language"
          onClick={toggleLanguage}
          aria-label={t("Switch to English", "切换到简体中文")}
        >
          <svg
            width="16"
            height="16"
            viewBox="0 0 20 20"
            fill="none"
            stroke="currentColor"
            strokeWidth="1.5"
            aria-hidden="true"
          >
            <circle cx="10" cy="10" r="8" />
            <ellipse cx="10" cy="10" rx="3.6" ry="8" />
            <path d="M2 10h16" />
          </svg>
          {t("EN", "中文")}
        </button>
        <div className="calibration-control">
          <button id="setup" onClick={() => setOpen(true)}>
            <span id="status" data-calibrated={display.calibrated}>
              {status(t)}
              {display.detail(t) && <small>{display.detail(t)}</small>}
            </span>
            {display.calibrated
              ? t("重新校准", "Recalibrate")
              : t("校准屏幕", "Calibrate")}
          </button>
          {!display.calibrated && (
            <div className="calibration-hint">
              {t("请先校准，再测量", "Calibrate first")}
              <svg viewBox="0 0 52 42" aria-hidden="true">
                <path d="M48 38 Q9 40 8 4 M2 14 L8 4 L16 13" />
              </svg>
            </div>
          )}
        </div>
        <a
          className="repo"
          href="https://github.com/lenuxo/MacRuler"
          target="_blank"
          rel="noopener noreferrer"
        >
          GitHub ↗
        </a>
      </header>
      <section
        className="notice"
        aria-label={t("测量精度说明", "Measurement accuracy")}
      >
        <div>
          <h2>
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              width="1.1em"
              height="1.1em"
            >
              <path
                fill="var(--accent)"
                d="M10 4Q12 .5 14 4L23 20Q24 22 21 22H3Q0 22 1 20Z"
              />
              <path
                stroke="var(--bg)"
                strokeWidth="2.3"
                strokeLinecap="round"
                d="M12 9v5m0 4v.1"
              />
            </svg>
            {t("网页版测量仅供参考", "Web measurements are approximate")}
          </h2>
          <p>
            {t(
              "浏览器难以确定屏幕的实际尺寸，校准后仍可能有误差。",
              "Screen size estimates can be off even after calibration.",
            )}
          </p>
          <p>
            {t(
              "为获得更准确的读数，强烈推荐使用 MacRuler 桌面版。",
              "For better accuracy, we recommend MacRuler for Mac.",
            )}
          </p>
        </div>
        <a
          href="https://github.com/lenuxo/MacRuler/releases/latest"
          target="_blank"
          rel="noopener noreferrer"
        >
          {t("下载 Mac 桌面版", "Download for Mac")} ↗
          <small>
            {t("GitHub 最新版 · DMG", "Latest on GitHub \u00b7 DMG")}
          </small>
        </a>
      </section>
      <main
        id="ruler"
        data-snapped={rotation === "snapped"}
        data-vertical={Math.round(angle / 90) % 2 === 1}
        style={{
          left: x,
          top: y,
          width: length + 48,
          transform: `translate(-50%,-50%) rotate(${angle}deg)`,
        }}
        onPointerDown={down}
        onPointerMove={move}
        onPointerUp={endDrag}
        onPointerCancel={endDrag}
        onLostPointerCapture={endDrag}
      >
        <div id="ticks">
          <svg>
            <defs>
              <linearGradient id="wash" x2="0" y2="1">
                <stop stopColor="var(--accent)" stopOpacity=".18" />
                <stop offset="1" stopColor="var(--accent)" stopOpacity="0" />
              </linearGradient>
              <clipPath id="clip">
                <rect width={offset + 24.5} height="70" />
              </clipPath>
              <Marks scale={scale} inches={inches} length={length} />
            </defs>
            <use href="#marks" />
            <g clipPath="url(#clip)" color="var(--accent)">
              <rect x="24" width="100%" height="58" fill="url(#wash)" />
              <use href="#marks" />
            </g>
          </svg>
        </div>
        <button
          id="unit"
          title={
            inches
              ? t("切换到毫米", "Switch to millimeters")
              : t("切换到英寸", "Switch to inches")
          }
          onClick={() => setInches((value) => !value)}
        >
          {inches ? "in" : "mm"}
        </button>
        <div id="marker" style={{ left: offset + 24 }} />
        {["left", "right"].map((side) => (
          <div
            key={side}
            id={"turn-" + side}
            className="turn"
            onDoubleClick={() => rotate(true)}
            title={t(
              "拖动旋转，双击切换横竖",
              "Drag to rotate. Double-click to switch orientation.",
            )}
          />
        ))}
        <div id="size" title={t("拖动改变长度", "Drag to resize")} />
        <nav
          style={{
            transform:
              "translateX(-50%) scale(" +
              Math.min(1, (length - 40) / 268) +
              ")",
          }}
        >
          <output>
            {rotation ? (
              <span id="angle">
                {rotation === "snapped" ? "✓ " : ""}
                {angle.toFixed(1)}°
              </span>
            ) : inches ? (
              (mm / 25.4).toFixed(3) + " in"
            ) : (
              mm.toFixed(1) + " mm"
            )}
          </output>
          <i></i>
          <button
            id="rotate"
            onClick={() => rotate()}
            title={t("旋转 90°", "Rotate 90\u00b0")}
          >
            <svg viewBox="0 0 24 24">
              <path d="M4 10V4m0 6h6M4 10a8.5 8.5 0 1 1 2 8" />
            </svg>
          </button>
          <button id="reset" onClick={reset} title={t("复位", "Reset")}>
            <svg viewBox="0 0 24 24">
              <circle cx="12" cy="12" r="7" />
              <path d="M12 1v6m0 10v6M1 12h6m10 0h6" />
            </svg>
          </button>
          <i></i>
          <button
            id="theme"
            onClick={() => document.documentElement.classList.toggle("dark")}
            title={t("切换明暗", "Toggle theme")}
          >
            <svg viewBox="0 0 24 24">
              <circle cx="12" cy="12" r="9" />
              <path fill="currentColor" d="M12 3a9 9 0 0 0 0 18Z" />
            </svg>
          </button>
          <button
            id="full"
            onClick={() =>
              document.fullscreenElement
                ? document.exitFullscreen()
                : document.documentElement.requestFullscreen()
            }
            title={t("切换全屏", "Toggle full screen")}
          >
            <svg viewBox="0 0 24 24">
              <path d="M3 9V3h6m6 0h6v6m0 6v6h-6m-6 0H3v-6" />
            </svg>
          </button>
        </nav>
      </main>
      {showGuides && angle === 0 && (
        <div className="guides" style={{ left: x, top: y, width: length + 48 }}>
          <div className="guide-measure">
            {t("拖动刻度测量", "Drag to measure")}
            <GuideArrow />
          </div>
          <div className="guide-move">
            <GuideArrow />
            {t("拖动尺身移动", "Drag to move")}
          </div>
          <div className="guide-turn">
            <GuideArrow />
            {t("拖动圆点旋转", "Drag to rotate")}
            <br />
            {t("双击切换横竖", "Double-click for 90°")}
          </div>
        </div>
      )}
      {open && (
        <Calibration
          t={t}
          model={model}
          detail={display.detail(t)}
          scale={scale}
          close={() => setOpen(false)}
          apply={apply}
        />
      )}
    </>
  );
}
document.documentElement.classList.toggle(
  "dark",
  matchMedia("(prefers-color-scheme: dark)").matches,
);
createRoot(document.getElementById("root")!).render(<App />);
