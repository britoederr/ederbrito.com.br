"use client";

import { useEffect, useId, useRef, useState } from "react";
import styles from "./Mermaid.module.scss";

type Scheme = "dark" | "light";

type MermaidApi = {
  initialize: (config: Record<string, unknown>) => void;
  parse: (text: string) => Promise<unknown>;
  render: (id: string, text: string) => Promise<{ svg: string }>;
};

const CAPTION = /^%%\s*caption:\s*(.+)\n/;

let renderQueue: Promise<unknown> = Promise.resolve();

function enqueue<T>(task: () => Promise<T>): Promise<T> {
  const run = renderQueue.then(task, task);
  renderQueue = run.then(
    () => undefined,
    () => undefined,
  );
  return run;
}

const FONT = "Geist, ui-sans-serif, system-ui, sans-serif";

function themeVariables(scheme: Scheme): Record<string, string | boolean> {
  if (scheme === "light") {
    return {
      darkMode: false,
      background: "transparent",
      fontFamily: FONT,
      fontSize: "15px",
      textColor: "#0f172a",
      titleColor: "#0f172a",
      lineColor: "#0e7490",
      primaryColor: "#cffafe",
      primaryTextColor: "#155e75",
      primaryBorderColor: "#0891b2",
      secondaryColor: "#f8fafc",
      secondaryTextColor: "#0f172a",
      secondaryBorderColor: "#94a3b8",
      tertiaryColor: "#f1f5f9",
      tertiaryTextColor: "#334155",
      tertiaryBorderColor: "#cbd5e1",
      mainBkg: "#cffafe",
      nodeBorder: "#0891b2",
      nodeTextColor: "#155e75",
      clusterBkg: "#f8fafc",
      clusterBorder: "#cbd5e1",
      edgeLabelBackground: "#ffffff",
    };
  }

  return {
    darkMode: true,
    background: "transparent",
    fontFamily: FONT,
    fontSize: "15px",
    textColor: "#e2e8f0",
    titleColor: "#f8fafc",
    lineColor: "#22d3ee",
    primaryColor: "#155e75",
    primaryTextColor: "#ecfeff",
    primaryBorderColor: "#67e8f9",
    secondaryColor: "#1e293b",
    secondaryTextColor: "#e2e8f0",
    secondaryBorderColor: "#64748b",
    tertiaryColor: "#0f172a",
    tertiaryTextColor: "#cbd5e1",
    tertiaryBorderColor: "#334155",
    mainBkg: "#155e75",
    nodeBorder: "#67e8f9",
    nodeTextColor: "#ecfeff",
    clusterBkg: "#0b1220",
    clusterBorder: "#334155",
    edgeLabelBackground: "#0f172a",
  };
}

function c4Theme(): Record<string, string | number | boolean> {
  return {
    diagramMarginX: 12,
    diagramMarginY: 12,
    c4ShapeMargin: 24,
    width: 228,
    wrap: true,
    person_bg_color: "#155e75",
    person_border_color: "#083344",
    external_person_bg_color: "#334155",
    external_person_border_color: "#475569",
    system_bg_color: "#0e7490",
    system_border_color: "#155e75",
    external_system_bg_color: "#334155",
    external_system_border_color: "#475569",
    container_bg_color: "#164e63",
    container_border_color: "#0e7490",
    external_container_bg_color: "#334155",
    external_container_border_color: "#475569",
  };
}

function tuneSvg(markup: string, scheme: Scheme): string {
  const ink = scheme === "dark" ? "#cbd5e1" : "#334155";
  return markup.replaceAll("#444444", ink);
}

function splitCaption(chart: string): { caption?: string; source: string } {
  const trimmed = chart.trim();
  const match = trimmed.match(CAPTION);
  if (!match) {
    return { source: trimmed };
  }

  return {
    caption: match[1]?.trim(),
    source: trimmed.slice(match[0].length).trim(),
  };
}

export function Mermaid({ chart }: { chart: string }) {
  const { caption, source } = splitCaption(chart);
  const reactId = useId().replace(/:/g, "");
  const hostRef = useRef<HTMLDivElement>(null);
  const [scheme, setScheme] = useState<Scheme | null>(null);
  const [svg, setSvg] = useState("");
  const [error, setError] = useState("");

  useEffect(() => {
    const root = document.documentElement;
    const read = () => {
      setScheme(root.getAttribute("data-theme") === "light" ? "light" : "dark");
    };
    read();
    const observer = new MutationObserver(read);
    observer.observe(root, { attributes: true, attributeFilter: ["data-theme"] });
    return () => observer.disconnect();
  }, []);

  useEffect(() => {
    if (!scheme || !source) {
      return;
    }

    let cancelled = false;

    enqueue(async () => {
      const mermaid = (await import("mermaid")).default as MermaidApi;
      mermaid.initialize({
        startOnLoad: false,
        securityLevel: "loose",
        suppressErrorRendering: true,
        theme: "base",
        look: "classic",
        fontFamily: FONT,
        themeVariables: themeVariables(scheme),
        c4: c4Theme(),
        flowchart: {
          curve: "basis",
          htmlLabels: true,
          padding: 14,
          nodeSpacing: 40,
          rankSpacing: 52,
          diagramPadding: 8,
        },
      });

      await mermaid.parse(source);
      const rendered = await mermaid.render(`mermaid-${reactId}`, source);
      return tuneSvg(rendered.svg, scheme);
    })
      .then((markup) => {
        if (!cancelled) {
          setSvg(markup);
          setError("");
        }
      })
      .catch((cause: unknown) => {
        if (!cancelled) {
          setSvg("");
          setError(cause instanceof Error ? cause.message : "Diagram failed to render");
        }
      });

    return () => {
      cancelled = true;
    };
  }, [reactId, scheme, source]);

  useEffect(() => {
    if (hostRef.current) {
      hostRef.current.innerHTML = svg;
    }
  }, [svg]);

  return (
    <figure className={styles.figure} aria-label={caption ?? "Diagram"}>
      {caption ? <figcaption className={styles.caption}>{caption}</figcaption> : null}
      <div className={styles.canvas} data-scheme={scheme ?? "dark"} aria-busy={!svg && !error}>
        <div ref={hostRef} className={styles.svg} hidden={!svg} />
        {error ? <p className={styles.error}>{error}</p> : null}
        {!svg && !error ? <div className={styles.skeleton} /> : null}
      </div>
    </figure>
  );
}
