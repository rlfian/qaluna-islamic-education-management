import { spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

const LAUNCHER = "C:\\Users\\Robby Hertansyah\\FigCraft\\figcraft-mcp-launcher.mjs";
const OUT_DIR = "C:\\Users\\Robby Hertansyah\\Documents\\Rio Alfian\\Codingan\\TQ\\design";
const OUT_FIGCRAFT = path.join(OUT_DIR, "tpq_digital_ui.figcraft");
const OUT_DART = path.join(OUT_DIR, "tpq_tokens.dart");

fs.mkdirSync(OUT_DIR, { recursive: true });

// Core Islamic Educational Theme Tokens (WCAG AA >= 4.5:1 / AAA verified)
const EMERALD_DEEP = "#064E3B";         // White on EmeraldDeep = 9.72:1 (AAA)
const EMERALD_MID = "#0D6E52";          // White on EmeraldMid = 6.23:1 (AA)
const EMERALD_DARK = "#04392B";         // Geometric header diagonal accent
const EMERALD_PILL_ON_DARK = "#0A5E47"; // Solid high-contrast pill over dark emerald (7.76:1)
const GOLD_FAB = "#F5B731";             // Warm gold accent & FAB (TEXT_DARK = 8.50:1, on Deep = 5.42:1)
const GREEN_CTA = "#16793E";            // Primary CTA green (White = 5.47:1 AA)
const GREEN_TEXT = "#115E34";           // Text green (SoftEmerald = 6.89:1 AA, Card = 7.85:1 AAA)
const INFO_BLUE = "#164E9E";            // Distinct informational royal accent (White = 8.02:1, SoftBlue = 7.12:1)
const AMBER_TEXT = "#8A4800";           // Warm amber text (SoftGold = 6.48:1 AA, Card = 6.98:1)
const CORAL = "#C8283B";                // Danger/Sakit/Ulang (White = 5.49:1 AA)
const CORAL_TEXT = "#A91D2F";           // Coral text (SoftCoral = 6.33:1 AA, Card = 7.23:1 AAA)
const TEXT_DARK = "#102A22";            // Deep forest charcoal ink (15.26:1 AAA)
const TEXT_MUTED = "#3D544C";           // High-contrast sage slate (7.16:1 - 8.17:1 AAA)
const TEXT_ON_HEADER_SUB = "#D0EFE3";   // Crisp mint subtitle on Emerald (7.93:1 AAA / 5.09:1 AA)
const BG_CANVAS = "#E4F0EB";
const BG_SCREEN = "#F7FBF9";
const BG_CARD = "#FFFFFF";
const SOFT_EMERALD = "#E3F4EC";
const SOFT_BLUE = "#EAF2FF";
const SOFT_GOLD = "#FFF6DF";
const SOFT_CORAL = "#FFEBEF";
const SOFT_GRAY = "#EDF4F1";
const SOFT_INPUT = "#F3F8F6";
const BORDER_CARD = "#C8DED5";

const COLOR_TO_VAR = {
  [EMERALD_DEEP]: "var_brand/emeraldDeep",
  [EMERALD_MID]: "var_brand/emeraldMid",
  [EMERALD_DARK]: "var_brand/emeraldDark",
  [EMERALD_PILL_ON_DARK]: "var_surface/onHeaderPill",
  [GOLD_FAB]: "var_brand/goldFab",
  [GREEN_CTA]: "var_brand/greenCta",
  [GREEN_TEXT]: "var_brand/greenText",
  [INFO_BLUE]: "var_brand/infoBlue",
  [AMBER_TEXT]: "var_brand/amberText",
  [CORAL]: "var_brand/coral",
  [CORAL_TEXT]: "var_brand/coralText",
  [BG_CANVAS]: "var_surface/canvas",
  [BG_SCREEN]: "var_surface/screen",
  [BG_CARD]: "var_surface/card",
  [SOFT_EMERALD]: "var_surface/softEmerald",
  [SOFT_BLUE]: "var_surface/softBlue",
  [SOFT_GOLD]: "var_surface/softGold",
  [SOFT_CORAL]: "var_surface/softCoral",
  [SOFT_GRAY]: "var_surface/softGray",
  [SOFT_INPUT]: "var_surface/input",
  [BORDER_CARD]: "var_border/card",
  [TEXT_DARK]: "var_text/dark",
  [TEXT_MUTED]: "var_text/muted",
  [TEXT_ON_HEADER_SUB]: "var_text/onHeaderSub",
};

const RADIUS_TO_VAR = {
  34: "var_radius/phone",
  16: "var_radius/card",
  14: "var_radius/button",
  10: "var_radius/pill",
  8: "var_radius/chip",
};

const SHADOW_PHONE = [{ type: "dropShadow", color: "#063D2D22", offset: [0, 18], radius: 36, spread: 0 }];
const SHADOW_CARD = [{ type: "dropShadow", color: "#063D2D12", offset: [0, 8], radius: 20, spread: 0 }];
const SHADOW_FAB = [{ type: "dropShadow", color: "#F5B73158", offset: [0, 6], radius: 14, spread: 0 }];
const SHADOW_PILL = [{ type: "dropShadow", color: "#16793E36", offset: [0, 6], radius: 14, spread: 0 }];
const SHADOW_OV = [{ type: "dropShadow", color: "#062A1F44", offset: [0, 16], radius: 32, spread: 0 }];

class Builder {
  constructor() {
    this.cmds = [];
    this.seq = 0;
    this.tags = {};
    this.fillQueue = new Map();
    this.radiusQueue = new Map();
    this.boundCount = 0;
  }
  uid(p) { return `${p}_${++this.seq}`; }
  add(command, params, tag) {
    const as = tag || this.uid("n");
    this.cmds.push({ command, params, as });
    if (tag) this.tags[tag] = this.cmds.length - 1;
    const ref = { $ref: as };
    if (command === "node.create" && params?.props) {
      const p = params.props;
      if (typeof p.fill === "string") {
        const vk = COLOR_TO_VAR[p.fill.toUpperCase()];
        if (vk) {
          if (!this.fillQueue.has(vk)) this.fillQueue.set(vk, []);
          this.fillQueue.get(vk).push(ref);
        }
      }
      if ((params.type === "frame" || params.type === "rectangle" || params.type === "component") && typeof p.cornerRadius === "number") {
        const rk = RADIUS_TO_VAR[p.cornerRadius];
        if (rk) {
          if (!this.radiusQueue.has(rk)) this.radiusQueue.set(rk, []);
          this.radiusQueue.get(rk).push(ref);
        }
      }
    }
    return ref;
  }
  flushTokenBinds(allIds) {
    for (const [vk, refs] of this.fillQueue.entries()) {
      const varId = allIds[vk];
      if (!varId || refs.length === 0) continue;
      this.cmds.push({ command: "variable.bind", params: { ids: refs, field: "fill", variable: varId }, as: this.uid("vb") });
      this.boundCount += refs.length;
    }
    for (const [rk, refs] of this.radiusQueue.entries()) {
      const varId = allIds[rk];
      if (!varId || refs.length === 0) continue;
      this.cmds.push({ command: "variable.bind", params: { ids: refs, field: "cornerRadius", variable: varId }, as: this.uid("rb") });
      this.boundCount += refs.length;
    }
    return this.boundCount;
  }
  frame(parent, x, y, width, height, props = {}, name, tag) {
    return this.add("node.create", { type: "frame", parent, x, y, width, height, name, props }, tag);
  }
  component(parent, x, y, width, height, props = {}, name, tag) {
    return this.add("node.create", { type: "component", parent, x, y, width, height, name, props }, tag);
  }
  instance(parent, componentId, x, y, propsOverride = null, tag = null) {
    const inst = this.add("instance.create", { component: componentId, x, y, parent }, tag);
    if (propsOverride) {
      this.add("instance.setProperties", { ids: [inst], properties: propsOverride });
    }
    return inst;
  }
  rect(parent, x, y, width, height, props = {}, name, tag) {
    return this.add("node.create", { type: "rectangle", parent, x, y, width, height, name, props }, tag);
  }
  ellipse(parent, x, y, width, height, props = {}, name, tag) {
    return this.add("node.create", { type: "ellipse", parent, x, y, width, height, name, props }, tag);
  }
  vec(parent, x, y, width, height, pathData, props = {}, name, tag) {
    return this.add("node.create", { type: "vector", parent, x, y, width, height, path: pathData, name, props }, tag);
  }
  txt(parent, x, y, textStr, props = {}, width, tag) {
    const size = Math.max(12, props.fontSize ?? 13);
    const params = { type: "text", parent, x, y, text: textStr, props: { fontFamily: "Nunito Sans", ...props, fontSize: size } };
    if (width !== undefined) params.width = width;
    return this.add("node.create", params, tag);
  }
  arabic(parent, x, y, textStr, props = {}, width, tag) {
    const size = Math.max(15, props.fontSize ?? 17);
    const params = { type: "text", parent, x, y, text: textStr, props: { fontFamily: "Noto Sans Arabic", textAlign: "right", ...props, fontSize: size } };
    if (width !== undefined) params.width = width;
    return this.add("node.create", params, tag);
  }
  pill(parent, x, y, w, h, fill, label, fg, fontSize = 12.5, fontStyle = "SemiBold", extra = {}, tag) {
    const name = extra.name ?? tag;
    const { name: _drop, ...cleanExtra } = extra;
    const f = this.frame(parent, x, y, w, h, {
      fill,
      cornerRadius: cleanExtra.cornerRadius ?? Math.min(14, Math.floor(h / 2)),
      layout: "horizontal",
      mainAlign: "center",
      crossAlign: "center",
      ...cleanExtra,
    }, name, tag);
    this.txt(f, 0, 0, label, { fontStyle, fontSize: Math.max(12, fontSize), fill: fg });
    return f;
  }
  // Consistent 20x20 vector icon primitives (strokeWidth 1.8, only M/L/Q/C/Z + ellipse)
  icon(parent, x, y, kind, color, sw = 1.8) {
    const wrap = this.frame(parent, x, y, 20, 20, { fill: null }, `Icon_${kind}`);
    if (kind === "home") {
      this.vec(wrap, 2, 2, 16, 16, "M0 7 L8 0 L16 7 M2 6 L2 16 L14 16 L14 6 M6 16 L6 10.5 L10 10.5 L10 16", { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "users") {
      this.ellipse(wrap, 4, 2, 6, 6, { fill: "none", stroke: color, strokeWeight: sw });
      this.vec(wrap, 1, 11, 12, 6, "M0 6 C0 2 3 0 6 0 C9 0 12 2 12 6", { fill: "none", stroke: color, strokeWeight: sw });
      this.ellipse(wrap, 12, 4, 4.5, 4.5, { fill: "none", stroke: color, strokeWeight: sw });
      this.vec(wrap, 13.5, 11.5, 5, 5.5, "M0 0 C2.5 0.5 4.5 2.5 4.5 5.5", { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "wallet") {
      this.rect(wrap, 2, 4, 16, 12, { fill: "none", stroke: color, strokeWeight: sw, cornerRadius: 3 });
      this.vec(wrap, 2, 8, 16, 5, "M0 0 L16 0 M11 4 L14 4", { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "book") {
      this.vec(wrap, 2, 3, 16, 14, "M0 1 C3 0 6 1 8 3 C10 1 13 0 16 1 L16 13 C13 12 10 13 8 14 C6 13 3 12 0 13 Z M8 3 L8 14", { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "calendar") {
      this.rect(wrap, 2.5, 4.5, 15, 13, { fill: "none", stroke: color, strokeWeight: sw, cornerRadius: 2.5 });
      this.vec(wrap, 2.5, 2, 15, 7, "M0 6.5 L15 6.5 M4.5 0 L4.5 4 M10.5 0 L10.5 4", { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "shield_check") {
      this.vec(wrap, 2.5, 1.5, 15, 17, "M7.5 0 L15 3 L15 8.5 C15 13 7.5 17 7.5 17 C7.5 17 0 13 0 8.5 L0 3 Z", { fill: "none", stroke: color, strokeWeight: sw });
      this.vec(wrap, 6.5, 7.5, 7.5, 5.5, "M0 3 L2.5 5.5 L7.5 0", { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "search") {
      this.ellipse(wrap, 2.5, 2.5, 11, 11, { fill: "none", stroke: color, strokeWeight: sw });
      this.vec(wrap, 12, 12, 5.5, 5.5, "M0 0 L5.5 5.5", { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "rosette") {
      this.vec(wrap, 1, 1, 18, 18, "M9 0 L12 3 L16 2 L15 6 L18 9 L15 12 L16 16 L12 15 L9 18 L6 15 L2 16 L3 12 L0 9 L3 6 L2 2 L6 3 Z", { fill: "none", stroke: color, strokeWeight: sw });
      this.ellipse(wrap, 7, 7, 6, 6, { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "doc_plus") {
      this.vec(wrap, 3, 2, 14, 16, "M0 0 L9 0 L14 5 L14 16 L0 16 Z M9 0 L9 5 L14 5 M7 8 L7 13 M4.5 10.5 L9.5 10.5", { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "mic") {
      this.rect(wrap, 7, 2, 6, 9, { fill: "none", stroke: color, strokeWeight: sw, cornerRadius: 3 });
      this.vec(wrap, 4.5, 9, 11, 9, "M0 0 C0 5 11 5 11 0 M5.5 4.2 L5.5 9 M2.5 9 L8.5 9", { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "sync") {
      this.vec(wrap, 2.5, 3, 15, 14, "M1 5 C2.5 1 8.5 0 12.5 3 L13.5 0.5 M14 9 C12.5 13 6.5 14 2.5 11 L1.5 13.5", { fill: "none", stroke: color, strokeWeight: sw });
    } else if (kind === "heart") {
      this.vec(wrap, 2, 3, 16, 14, "M8 14 C8 14 0 9.5 0 4.5 C0 1.8 2.2 0 4.5 0 C6.2 0 7.4 1 8 2 C8.6 1 9.8 0 11.5 0 C13.8 0 16 1.8 16 4.5 C16 9.5 8 14 8 14 Z", { fill: "none", stroke: color, strokeWeight: sw });
    }
    return wrap;
  }
  iconBadge(parent, x, y, boxSize, bg, kind, fg, iconScale = 1) {
    const b = this.frame(parent, x, y, boxSize, boxSize, {
      fill: bg,
      cornerRadius: Math.round(boxSize / 2),
      layout: "horizontal",
      mainAlign: "center",
      crossAlign: "center",
    }, `Badge_${kind}`);
    this.icon(b, 0, 0, kind, fg, iconScale > 1 ? 2.0 : 1.8);
    return b;
  }
  headerPrimary(parent, allIds, title, subtitle, height = 148, backTag = null, badgeText = null, badgeTag = null, hasLockIcon = false) {
    // Solid EMERALD_DEEP base rect under gradient preserves token binding & exact WCAG background audit
    this.rect(parent, 0, 0, 360, height, { fill: EMERALD_DEEP });
    this.rect(parent, 0, 0, 360, height, {
      fills: [{ type: "linearGradient", stops: [EMERALD_DEEP, EMERALD_MID], from: [0, 0], to: [1, 1] }],
    });
    this.vec(parent, 0, 0, 195, height, `M0 0 L195 0 L85 ${height} L0 ${height} Z`, { fill: EMERALD_DARK, opacity: 0.45 });
    if (backTag) {
      this.instance(parent, allIds.comp_back_set, 16, 12, null, backTag);
    }
    if (badgeText) {
      const badge = this.frame(parent, 214, 12, 130, 48, {
        fill: EMERALD_PILL_ON_DARK,
        cornerRadius: 16,
        layout: "horizontal",
        gap: 6,
        mainAlign: "center",
        crossAlign: "center",
      }, badgeTag || "BadgeHeader", badgeTag);
      if (hasLockIcon) {
        this.vec(badge, 0, 0, 11, 13, "M2 6 L9 6 L9 12 L2 12 Z M3.5 6 L3.5 3.5 C3.5 2 7.5 2 7.5 3.5 L7.5 6", { fill: "none", stroke: "#FFFFFF", strokeWeight: 1.6 });
      }
      this.txt(badge, 0, 0, badgeText, { fontStyle: "SemiBold", fontSize: 12.5, fill: "#FFFFFF" });
    }
    this.txt(parent, 24, 66, title, { fontStyle: "Bold", fontSize: 21, fill: "#FFFFFF" });
    this.txt(parent, 24, 96, subtitle, { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_ON_HEADER_SUB }, 312);
  }
  headerWhite(parent, allIds, title, backTag = null, rightPill = null, rightTag = null) {
    const bar = this.frame(parent, 0, 0, 360, 64, { fill: BG_CARD });
    if (backTag) {
      this.instance(bar, allIds.comp_back_set, 14, 8, { Theme: "OnWhite" }, backTag);
    }
    this.txt(bar, rightPill ? 122 : 124, 19, title, { fontStyle: "Bold", fontSize: 15, fill: TEXT_DARK, textAlign: rightPill ? "center" : "left" }, rightPill ? 132 : 222);
    if (rightPill) {
      this.pill(bar, 260, 8, 86, 48, SOFT_EMERALD, rightPill, GREEN_TEXT, 12.5, "Bold", { cornerRadius: 16 }, rightTag);
    }
    return bar;
  }
  avatar(parent, x, y, bgColor, shirtColor, letter = null) {
    const av = this.frame(parent, x, y, 42, 42, { fill: bgColor, cornerRadius: 21, clip: true, stroke: "#FFFFFF", strokeWeight: 2 });
    if (letter) {
      const wrap = this.frame(av, 0, 0, 42, 42, { fill: null, layout: "horizontal", mainAlign: "center", crossAlign: "center" });
      this.txt(wrap, 0, 0, letter, { fontStyle: "Bold", fontSize: 16, fill: shirtColor });
    } else {
      this.ellipse(av, 13, 7, 16, 16, { fill: "#FFD3B6" });
      this.rect(av, 14, 5, 14, 6, { fill: TEXT_DARK, cornerRadius: [4, 4, 1, 1] });
      this.ellipse(av, 7, 26, 28, 22, { fill: shirtColor });
    }
    return av;
  }
  bottomNavLabeled(parent, allIds, leftLabel, centerLabel, rightLabel, tagPrefix = "nav", activeVariant = "Tengah") {
    this.instance(parent, allIds.comp_nav_set, 0, 654, { Aktif: activeVariant, Kiri: leftLabel, Tengah: centerLabel, Kanan: rightLabel });
    this.frame(parent, 16, 694, 102, 56, { fill: null }, "NavHit_Left", `${tagPrefix}_left`);
    this.frame(parent, 242, 694, 102, 56, { fill: null }, "NavHit_Right", `${tagPrefix}_right`);
    this.frame(parent, 154, 660, 52, 52, { fill: null, cornerRadius: 26 }, "NavHit_FAB", `${tagPrefix}_fab`);
  }
  flowArrow(x1, y, x2, label) {
    const w = Math.max(20, x2 - x1);
    const midX = x1 + w / 2;
    this.add("node.create", {
      type: "arrow",
      x: x1,
      y,
      width: w,
      height: 0,
      props: { stroke: EMERALD_MID, strokeWeight: 2.2, endCap: "triangleArrow" },
    });
    if (label) {
      this.pill(undefined, midX - 62, y - 34, 124, 26, BG_CARD, label, EMERALD_DEEP, 12, "Bold", {
        cornerRadius: 11,
        stroke: BORDER_CARD,
        strokeWeight: 1,
        name: "BadgeFlowLabel",
      });
    }
  }
}

const COL_X = [100, 600, 1100, 1600, 2100];
const COL_X3 = [100, 580, 1060];
const SCREEN_Y = 180;
const ROW_Y = [170, 1040];

// =========================================================================
// DESIGN TOKENS COLLECTION
// =========================================================================
function buildTokens() {
  const b = new Builder();
  const col = b.add("variable.createCollection", { name: "TPQ Tokens", modes: ["Light"] }, "col");
  const defs = [
    ["brand/emeraldDeep", "color", EMERALD_DEEP],
    ["brand/emeraldMid", "color", EMERALD_MID],
    ["brand/emeraldDark", "color", EMERALD_DARK],
    ["brand/goldFab", "color", GOLD_FAB],
    ["brand/greenCta", "color", GREEN_CTA],
    ["brand/greenText", "color", GREEN_TEXT],
    ["brand/infoBlue", "color", INFO_BLUE],
    ["brand/amberText", "color", AMBER_TEXT],
    ["brand/coral", "color", CORAL],
    ["brand/coralText", "color", CORAL_TEXT],
    ["surface/canvas", "color", BG_CANVAS],
    ["surface/screen", "color", BG_SCREEN],
    ["surface/card", "color", BG_CARD],
    ["surface/onHeaderPill", "color", EMERALD_PILL_ON_DARK],
    ["surface/softEmerald", "color", SOFT_EMERALD],
    ["surface/softBlue", "color", SOFT_BLUE],
    ["surface/softGold", "color", SOFT_GOLD],
    ["surface/softCoral", "color", SOFT_CORAL],
    ["surface/softGray", "color", SOFT_GRAY],
    ["surface/input", "color", SOFT_INPUT],
    ["border/card", "color", BORDER_CARD],
    ["text/dark", "color", TEXT_DARK],
    ["text/muted", "color", TEXT_MUTED],
    ["text/onHeaderSub", "color", TEXT_ON_HEADER_SUB],
    ["radius/phone", "number", 34],
    ["radius/card", "number", 16],
    ["radius/button", "number", 14],
    ["radius/pill", "number", 10],
    ["radius/chip", "number", 8],
  ];
  for (const [name, type, value] of defs) {
    b.add("variable.create", { collection: col, name, type, value }, `var_${name}`);
  }
  return b;
}

// =========================================================================
// PAGE 0: REUSABLE MAIN COMPONENTS, INTERACTIVE VARIANTS & OVERLAYS
// =========================================================================
function buildPage0Components(allIds) {
  const b = new Builder();
  b.add("page.rename", { name: "00 • Komponen, Varian & Overlay" });
  b.add("page.setBackground", { color: BG_CANVAS });

  b.txt(undefined, 80, 28, "Sistem Komponen TPQ Digital — Tema Zamrud Islami, Ikon Vektor & Overlay Aman", { fontStyle: "Bold", fontSize: 23, fill: TEXT_DARK });
  b.txt(undefined, 80, 62, "Sesuai referensi UI/UX Pro Max: palet Hijau Zamrud & Emas Hangat, font ramah Nunito Sans + Noto Sans Arabic, kontras AA/AAA, sentuh >=48dp.", { fontStyle: "Regular", fontSize: 13, fill: TEXT_MUTED }, 1900);
  b.pill(undefined, 80, 96, 660, 30, SOFT_EMERALD, "SEMUA KOMPONEN & LAYAR TERIKAT KE VARIABEL 'TPQ TOKENS'", GREEN_TEXT, 12, "Bold", { cornerRadius: 8, sizingH: "hug", padding: [0, 14, 0, 14], name: "BannerHeaderInfo" });

  b.txt(undefined, 80, 148, "Bagian 1 • Navigasi, Tema & Tipografi", { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK });
  b.txt(undefined, 500, 148, "Bagian 2 • Varian Pilihan Lokal Interaktif (Ketuk Berubah State)", { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK });
  b.txt(undefined, 1690, 148, "Bagian 3 • Overlay Konfirmasi, Status & Bantuan Awam", { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK });

  // --- SECTION 1: Button/Back (OnDark | OnWhite) 48px high touch target ---
  b.txt(undefined, 80, 176, "Button/Back (Theme=OnBlue | OnWhite • 48dp)", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  b.rect(undefined, 80, 210, 122, 64, { fill: EMERALD_DEEP, cornerRadius: 10 });
  const bkDark = b.component(undefined, 88, 218, 106, 48, {
    fill: EMERALD_PILL_ON_DARK,
    cornerRadius: 16,
    layout: "horizontal",
    gap: 6,
    mainAlign: "center",
    crossAlign: "center",
  }, "Theme=OnBlue");
  b.vec(bkDark, 0, 0, 11, 10, "M5 0 L0 5 L5 10 M0 5 L11 5", { fill: "none", stroke: "#FFFFFF", strokeWeight: 1.8 });
  b.txt(bkDark, 0, 0, "Kembali", { fontStyle: "Bold", fontSize: 12.5, fill: "#FFFFFF" });

  const bkWhite = b.component(undefined, 216, 218, 104, 48, {
    fill: SOFT_GRAY,
    cornerRadius: 16,
    layout: "horizontal",
    gap: 5,
    mainAlign: "center",
    crossAlign: "center",
  }, "Theme=OnWhite");
  b.vec(bkWhite, 0, 0, 11, 10, "M5 0 L0 5 L5 10 M0 5 L11 5", { fill: "none", stroke: TEXT_DARK, strokeWeight: 1.8 });
  b.txt(bkWhite, 0, 0, "Kembali", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_DARK });
  b.add("component.combineVariants", { ids: [bkDark, bkWhite] }, "comp_back_set");

  // --- SECTION 1: Nav/BottomBar3Tab (Aktif=Tengah | Kiri | Kanan + vector icons!) ---
  b.txt(undefined, 80, 308, "Nav/BottomBar3Tab (Aktif=Tengah | Kiri | Kanan • Ikon Vektor)", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  function makeNavVariant(vx, vy, val, activeSide) {
    const navC = b.component(undefined, vx, vy, 360, 106, { fill: null }, `Aktif=${val}`);
    b.vec(navC, 0, 32, 360, 74, "M0 18 Q0 0 18 0 L122 0 C138 0 144 34 180 34 C216 34 222 0 238 0 L342 0 Q360 0 360 18 L360 74 L0 74 Z", { fill: EMERALD_DEEP });
    b.ellipse(navC, 148, 0, 64, 64, { fill: BG_SCREEN });
    const navL = b.frame(navC, 16, 38, 102, 58, { fill: null, layout: "vertical", mainAlign: "center", crossAlign: "center", gap: 3 });
    b.icon(navL, 0, 0, "home", activeSide === "Kiri" ? GOLD_FAB : "#FFFFFF", activeSide === "Kiri" ? 2.1 : 1.8);
    const navTxtL = b.txt(navL, 0, 0, "Beranda", { fontStyle: activeSide === "Kiri" ? "Bold" : "SemiBold", fontSize: 12.5, fill: activeSide === "Kiri" ? GOLD_FAB : "#FFFFFF" });
    if (activeSide === "Kiri") {
      b.rect(navL, 0, 0, 28, 3, { fill: GOLD_FAB, cornerRadius: 2 });
    }
    const navR = b.frame(navC, 242, 38, 102, 58, { fill: null, layout: "vertical", mainAlign: "center", crossAlign: "center", gap: 3 });
    b.icon(navR, 0, 0, "shield_check", activeSide === "Kanan" ? GOLD_FAB : "#FFFFFF", activeSide === "Kanan" ? 2.1 : 1.8);
    const navTxtR = b.txt(navR, 0, 0, "Cadangan", { fontStyle: activeSide === "Kanan" ? "Bold" : "SemiBold", fontSize: 12.5, fill: activeSide === "Kanan" ? GOLD_FAB : "#FFFFFF" });
    if (activeSide === "Kanan") {
      b.rect(navR, 0, 0, 28, 3, { fill: GOLD_FAB, cornerRadius: 2 });
    }
    const navFab = b.frame(navC, 154, 6, 52, 52, { fill: GOLD_FAB, cornerRadius: 26, effects: SHADOW_FAB });
    b.rect(navFab, 24.5, 16, 3, 20, { fill: TEXT_DARK, cornerRadius: 1.5 });
    b.rect(navFab, 16, 24.5, 20, 3, { fill: TEXT_DARK, cornerRadius: 1.5 });
    const navTxtC = b.txt(navC, 128, 70, "Catat Kas", { fontStyle: activeSide === "Tengah" ? "Bold" : "SemiBold", fontSize: 12.5, fill: activeSide === "Tengah" ? GOLD_FAB : "#FFFFFF", textAlign: "center" }, 104);
    if (activeSide === "Tengah") {
      b.rect(navC, 166, 94, 28, 3, { fill: GOLD_FAB, cornerRadius: 2 });
    }
    return { navC, navTxtL, navTxtC, navTxtR };
  }
  const nvMid = makeNavVariant(80, 352, "Tengah", "Tengah");
  const nvLeft = makeNavVariant(80, 476, "Kiri", "Kiri");
  const nvRight = makeNavVariant(80, 600, "Kanan", "Kanan");
  const navSet = b.add("component.combineVariants", { ids: [nvMid.navC, nvLeft.navC, nvRight.navC] }, "comp_nav_set");
  b.add("component.addProperty", { id: navSet, name: "Kiri", type: "text", layer: nvMid.navTxtL, default: "Beranda" });
  b.add("component.addProperty", { id: navSet, name: "Tengah", type: "text", layer: nvMid.navTxtC, default: "Catat Kas" });
  b.add("component.addProperty", { id: navSet, name: "Kanan", type: "text", layer: nvMid.navTxtR, default: "Cadangan" });
  for (const nv of [nvLeft, nvRight]) {
    b.add("component.bindProperty", { layer: nv.navTxtL, property: "Kiri", field: "characters" });
    b.add("component.bindProperty", { layer: nv.navTxtC, property: "Tengah", field: "characters" });
    b.add("component.bindProperty", { layer: nv.navTxtR, property: "Kanan", field: "characters" });
  }

  // Reference Theme & Icon Legend Card on Page 0 below Nav
  const refCard = b.frame(undefined, 80, 756, 360, 560, { fill: BG_CARD, cornerRadius: 20, effects: SHADOW_CARD, stroke: BORDER_CARD, strokeWeight: 1 }, "Card_Referensi_Tema_Ikon");
  b.txt(refCard, 20, 18, "Standar Tema & Sistem Ikon TPQ Digital", { fontStyle: "Bold", fontSize: 15, fill: TEXT_DARK });
  b.txt(refCard, 20, 44, "Palet Zamrud Pendidikan Islami + Emas Hangat + aksen Info Biru agar setiap peran & status mudah dibedakan.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED }, 320);

  const swatches = [
    ["Zamrud Utama", EMERALD_DEEP, "#FFFFFF"],
    ["Emas Sorot", GOLD_FAB, TEXT_DARK],
    ["Sukses / Hafal", GREEN_CTA, "#FFFFFF"],
    ["Info / Cari", INFO_BLUE, "#FFFFFF"],
    ["Peringatan", AMBER_TEXT, "#FFFFFF"],
    ["Batal / Ulang", CORAL, "#FFFFFF"],
  ];
  swatches.forEach(([nm, bg, fg], idx) => {
    b.pill(refCard, 20 + (idx % 2) * 164, 98 + Math.floor(idx / 2) * 44, 156, 36, bg, nm, fg, 12, "Bold", { cornerRadius: 10, name: `Swatch_${idx}` });
  });

  b.txt(refCard, 20, 240, "Keluarga Ikon Vektor Konsisten (Stroke 1.8px):", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  const iconShowcase = [
    ["home", "Beranda", SOFT_EMERALD, GREEN_TEXT],
    ["users", "Santri", SOFT_BLUE, INFO_BLUE],
    ["wallet", "Infaq", SOFT_EMERALD, GREEN_TEXT],
    ["book", "Mengaji", SOFT_GOLD, AMBER_TEXT],
    ["calendar", "Jadwal", SOFT_BLUE, INFO_BLUE],
    ["shield_check", "Aman", SOFT_EMERALD, GREEN_TEXT],
    ["search", "Cari", SOFT_GRAY, TEXT_DARK],
    ["rosette", "Piagam", SOFT_GOLD, AMBER_TEXT],
  ];
  iconShowcase.forEach(([ik, ilbl, ibg, ifg], idx) => {
    const colIdx = idx % 4;
    const rowIdx = Math.floor(idx / 4);
    const ix = 20 + colIdx * 82;
    const iy = 270 + rowIdx * 68;
    b.iconBadge(refCard, ix + 18, iy, 38, ibg, ik, ifg);
    b.txt(refCard, ix, iy + 42, ilbl, { fontStyle: "SemiBold", fontSize: 12, fill: TEXT_DARK, textAlign: "center" }, 74);
  });

  b.frame(refCard, 20, 418, 320, 120, { fill: SOFT_EMERALD, cornerRadius: 14, stroke: EMERALD_MID, strokeWeight: 1 });
  b.txt(refCard, 34, 428, "Font Ramah & Dukungan Tulisan Arab:", { fontStyle: "Bold", fontSize: 12.5, fill: GREEN_TEXT });
  b.arabic(refCard, 34, 456, "بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ • عَمَّ يَتَسَاءَلُونَ", { fontSize: 17, fontStyle: "Bold", fill: EMERALD_DEEP }, 292);
  b.txt(refCard, 34, 496, "Nunito Sans (UI ramah awam) + Noto Sans Arabic (RTL).", { fontStyle: "Regular", fontSize: 12, fill: TEXT_DARK }, 292);

  function buildSelectorSet(x, y, w, h, label, propName, setTag, variants, gapY = 8) {
    b.txt(undefined, x, y - 42, label, { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
    const varRefs = [];
    const perVarButtons = [];
    variants.forEach((vDef, vIdx) => {
      const vy = y + vIdx * (h + gapY);
      const vc = b.component(undefined, x, vy, w, h, { fill: null, ...(vDef.containerProps || {}) }, `${propName}=${vDef.val}`);
      varRefs.push(vc);
      const btnRefs = [];
      for (const item of vDef.items) {
        const p = b.pill(vc, item.x, item.y, item.w, item.h, item.bg, item.text, item.fg, item.fs ?? 12.5, item.weight ?? "Bold", { cornerRadius: item.r ?? 10, ...(item.extra || {}) });
        btnRefs.push({ ref: p, targetIdx: item.to });
      }
      perVarButtons.push(btnRefs);
    });
    const setRef = b.add("component.combineVariants", { ids: varRefs }, setTag);
    perVarButtons.forEach((btnList, vIdx) => {
      for (const { ref, targetIdx } of btnList) {
        if (targetIdx !== undefined && targetIdx !== vIdx) {
          b.add("proto.interaction.add", {
            id: ref,
            trigger: { type: "onClick" },
            action: { type: "changeTo", dest: varRefs[targetIdx] },
          });
        }
      }
    });
    return setRef;
  }

  // --- SECTION 2: COL M1 (x = 500) ---
  b.txt(undefined, 500, 176, "Chip/AbsenSantri (U2: 120x48dp • 4 Status)", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  const abH = b.component(undefined, 500, 218, 120, 48, { fill: GREEN_CTA, cornerRadius: 12, layout: "horizontal", mainAlign: "center", crossAlign: "center" }, "Status=Hadir");
  b.txt(abH, 0, 0, "Hadir ✓", { fontStyle: "Bold", fontSize: 13, fill: "#FFFFFF" });
  const abI = b.component(undefined, 632, 218, 120, 48, { fill: GOLD_FAB, cornerRadius: 12, layout: "horizontal", mainAlign: "center", crossAlign: "center" }, "Status=Izin");
  b.txt(abI, 0, 0, "Izin", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  const abS = b.component(undefined, 500, 274, 120, 48, { fill: CORAL, cornerRadius: 12, layout: "horizontal", mainAlign: "center", crossAlign: "center" }, "Status=Sakit");
  b.txt(abS, 0, 0, "Sakit", { fontStyle: "Bold", fontSize: 13, fill: "#FFFFFF" });
  const abA = b.component(undefined, 632, 274, 120, 48, { fill: SOFT_GRAY, cornerRadius: 12, stroke: BORDER_CARD, strokeWeight: 1.5, layout: "horizontal", mainAlign: "center", crossAlign: "center" }, "Status=Alfa");
  b.txt(abA, 0, 0, "Alfa", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.add("component.combineVariants", { ids: [abH, abI, abS, abA] }, "comp_absen_set");
  b.add("proto.interaction.add", { id: abH, trigger: { type: "onClick" }, action: { type: "changeTo", dest: abI } });
  b.add("proto.interaction.add", { id: abI, trigger: { type: "onClick" }, action: { type: "changeTo", dest: abS } });
  b.add("proto.interaction.add", { id: abS, trigger: { type: "onClick" }, action: { type: "changeTo", dest: abA } });
  b.add("proto.interaction.add", { id: abA, trigger: { type: "onClick" }, action: { type: "changeTo", dest: abH } });

  b.txt(undefined, 500, 358, "Chip/StatusInfaq (A3: 134x48dp • WCAG AA)", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  const infBelum = b.component(undefined, 500, 400, 134, 48, { fill: EMERALD_DEEP, cornerRadius: 12, layout: "horizontal", mainAlign: "center", crossAlign: "center" }, "Status=Belum");
  b.txt(infBelum, 0, 0, "Tandai Lunas ✓", { fontStyle: "Bold", fontSize: 12.5, fill: "#FFFFFF" });
  const infLunas = b.component(undefined, 646, 400, 134, 48, { fill: SOFT_EMERALD, cornerRadius: 12, layout: "horizontal", mainAlign: "center", crossAlign: "center" }, "Status=Lunas");
  b.txt(infLunas, 0, 0, "SUDAH BAYAR ✓", { fontStyle: "Bold", fontSize: 12.5, fill: GREEN_TEXT });
  b.add("component.combineVariants", { ids: [infBelum, infLunas] }, "comp_infaq_set");
  b.add("proto.interaction.add", { id: infBelum, trigger: { type: "onClick" }, action: { type: "changeTo", dest: infLunas } });
  b.add("proto.interaction.add", { id: infLunas, trigger: { type: "onClick" }, action: { type: "changeTo", dest: infBelum } });

  b.txt(undefined, 500, 484, "Toggle/LiburTPQ (A5: 320x48dp • Ketuk Ubah)", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  const libAktif = b.component(undefined, 500, 526, 320, 48, { fill: SOFT_GOLD, cornerRadius: 14, stroke: GOLD_FAB, strokeWeight: 1.5, layout: "horizontal", mainAlign: "center", crossAlign: "center" }, "Status=Aktif");
  b.txt(libAktif, 0, 0, "Hari Ini TPQ Libur (Matikan Absen)", { fontStyle: "Bold", fontSize: 12.5, fill: AMBER_TEXT });
  const libOff = b.component(undefined, 500, 582, 320, 48, { fill: SOFT_CORAL, cornerRadius: 14, stroke: CORAL, strokeWeight: 1.5, layout: "horizontal", mainAlign: "center", crossAlign: "center" }, "Status=Libur");
  b.txt(libOff, 0, 0, "TPQ Sedang Libur ✓ (Ketuk Aktifkan)", { fontStyle: "Bold", fontSize: 12.5, fill: CORAL_TEXT });
  b.add("component.combineVariants", { ids: [libAktif, libOff] }, "comp_libur_set");
  b.add("proto.interaction.add", { id: libAktif, trigger: { type: "onClick" }, action: { type: "changeTo", dest: libOff } });
  b.add("proto.interaction.add", { id: libOff, trigger: { type: "onClick" }, action: { type: "changeTo", dest: libAktif } });

  b.txt(undefined, 500, 666, "Toggle/RekamSuara (U3: 288x48dp • 3 Status)", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  const rec1 = b.component(undefined, 500, 708, 288, 48, { fill: SOFT_BLUE, cornerRadius: 12, layout: "horizontal", mainAlign: "center", crossAlign: "center", gap: 8 }, "Status=Siap");
  b.icon(rec1, 0, 0, "mic", INFO_BLUE);
  b.txt(rec1, 0, 0, "Rekam Suara Mengaji (15 Detik)", { fontStyle: "Bold", fontSize: 12.5, fill: INFO_BLUE });
  const rec2 = b.component(undefined, 500, 764, 288, 48, { fill: SOFT_CORAL, cornerRadius: 12, stroke: CORAL, strokeWeight: 1, layout: "horizontal", mainAlign: "center", crossAlign: "center" }, "Status=Merekam");
  b.txt(rec2, 0, 0, "Merekam 00:08... (Ketuk Selesai)", { fontStyle: "Bold", fontSize: 12.5, fill: CORAL_TEXT });
  const rec3 = b.component(undefined, 500, 820, 288, 48, { fill: SOFT_EMERALD, cornerRadius: 12, stroke: GREEN_CTA, strokeWeight: 1, layout: "horizontal", mainAlign: "center", crossAlign: "center" }, "Status=Tersimpan");
  b.txt(rec3, 0, 0, "Suara Tersimpan ✓ (Ketuk Ulang)", { fontStyle: "Bold", fontSize: 12.5, fill: GREEN_TEXT });
  b.add("component.combineVariants", { ids: [rec1, rec2, rec3] }, "comp_rekam_set");
  b.add("proto.interaction.add", { id: rec1, trigger: { type: "onClick" }, action: { type: "changeTo", dest: rec2 } });
  b.add("proto.interaction.add", { id: rec2, trigger: { type: "onClick" }, action: { type: "changeTo", dest: rec3 } });
  b.add("proto.interaction.add", { id: rec3, trigger: { type: "onClick" }, action: { type: "changeTo", dest: rec1 } });

  buildSelectorSet(500, 946, 320, 54, "Selector/TabAntrean (U1: 48dp • Belum / Sudah Setor)", "Tab", "comp_tab_antrean", [
    {
      val: "BelumSetor",
      containerProps: { fill: SOFT_EMERALD, cornerRadius: 12 },
      items: [
        { x: 3, y: 3, w: 155, h: 48, bg: EMERALD_DEEP, text: "Belum Setor (5)", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 9, to: 0 },
        { x: 162, y: 3, w: 155, h: 48, bg: SOFT_EMERALD, text: "Sudah Setor (10)", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 1 },
      ],
    },
    {
      val: "SudahSetor",
      containerProps: { fill: SOFT_EMERALD, cornerRadius: 12 },
      items: [
        { x: 3, y: 3, w: 155, h: 48, bg: SOFT_EMERALD, text: "Belum Setor (5)", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 0 },
        { x: 162, y: 3, w: 155, h: 48, bg: EMERALD_DEEP, text: "Sudah Setor (10) ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 9, to: 1 },
      ],
    },
  ]);

  buildSelectorSet(500, 1140, 288, 48, "Selector/PorsiAyat (U3: 48dp • +5 / +10 / Penuh)", "Porsi", "comp_porsi_ayat", [
    {
      val: "Default",
      items: [
        { x: 0, y: 0, w: 78, h: 48, bg: SOFT_GRAY, text: "+5 Ayat", fg: TEXT_DARK, fs: 12.5, r: 10, to: 1 },
        { x: 86, y: 0, w: 84, h: 48, bg: SOFT_GRAY, text: "+10 Ayat", fg: TEXT_DARK, fs: 12.5, r: 10, to: 2 },
        { x: 178, y: 0, w: 110, h: 48, bg: SOFT_EMERALD, text: "Hafal Penuh ✓", fg: GREEN_TEXT, fs: 12.5, r: 10, to: 3 },
      ],
    },
    {
      val: "Plus5",
      items: [
        { x: 0, y: 0, w: 78, h: 48, bg: EMERALD_DEEP, text: "+5 ✓", fg: "#FFFFFF", fs: 12.5, r: 10, to: 0 },
        { x: 86, y: 0, w: 84, h: 48, bg: SOFT_GRAY, text: "+10 Ayat", fg: TEXT_DARK, fs: 12.5, r: 10, to: 2 },
        { x: 178, y: 0, w: 110, h: 48, bg: SOFT_GRAY, text: "Hafal Penuh", fg: TEXT_DARK, fs: 12.5, r: 10, to: 3 },
      ],
    },
    {
      val: "Plus10",
      items: [
        { x: 0, y: 0, w: 78, h: 48, bg: SOFT_GRAY, text: "+5 Ayat", fg: TEXT_DARK, fs: 12.5, r: 10, to: 1 },
        { x: 86, y: 0, w: 84, h: 48, bg: EMERALD_DEEP, text: "+10 ✓", fg: "#FFFFFF", fs: 12.5, r: 10, to: 0 },
        { x: 178, y: 0, w: 110, h: 48, bg: SOFT_GRAY, text: "Hafal Penuh", fg: TEXT_DARK, fs: 12.5, r: 10, to: 3 },
      ],
    },
    {
      val: "Penuh",
      items: [
        { x: 0, y: 0, w: 78, h: 48, bg: SOFT_GRAY, text: "+5 Ayat", fg: TEXT_DARK, fs: 12.5, r: 10, to: 1 },
        { x: 86, y: 0, w: 84, h: 48, bg: SOFT_GRAY, text: "+10 Ayat", fg: TEXT_DARK, fs: 12.5, r: 10, to: 2 },
        { x: 178, y: 0, w: 110, h: 48, bg: GREEN_CTA, text: "Hafal Penuh ✓", fg: "#FFFFFF", fs: 12.5, r: 10, to: 0 },
      ],
    },
  ]);

  // --- SECTION 2: COL M2 (x = 930) ---
  buildSelectorSet(930, 218, 288, 52, "Selector/NilaiBacaan (U3: 52dp • WCAG AA)", "Nilai", "comp_nilai_bacaan", [
    {
      val: "Lancar",
      items: [
        { x: 0, y: 0, w: 92, h: 52, bg: GREEN_CTA, text: "Lancar ✓", fg: "#FFFFFF", fs: 13, r: 12, to: 0 },
        { x: 98, y: 0, w: 92, h: 52, bg: SOFT_GOLD, text: "Cukup", fg: AMBER_TEXT, fs: 13, r: 12, to: 1 },
        { x: 196, y: 0, w: 92, h: 52, bg: SOFT_CORAL, text: "Ulang", fg: CORAL_TEXT, fs: 13, r: 12, to: 2 },
      ],
    },
    {
      val: "Cukup",
      items: [
        { x: 0, y: 0, w: 92, h: 52, bg: SOFT_EMERALD, text: "Lancar", fg: GREEN_TEXT, fs: 13, r: 12, to: 0 },
        { x: 98, y: 0, w: 92, h: 52, bg: GOLD_FAB, text: "Cukup ✓", fg: TEXT_DARK, fs: 13, r: 12, to: 1 },
        { x: 196, y: 0, w: 92, h: 52, bg: SOFT_CORAL, text: "Ulang", fg: CORAL_TEXT, fs: 13, r: 12, to: 2 },
      ],
    },
    {
      val: "Ulang",
      items: [
        { x: 0, y: 0, w: 92, h: 52, bg: SOFT_EMERALD, text: "Lancar", fg: GREEN_TEXT, fs: 13, r: 12, to: 0 },
        { x: 98, y: 0, w: 92, h: 52, bg: SOFT_GOLD, text: "Cukup", fg: AMBER_TEXT, fs: 13, r: 12, to: 1 },
        { x: 196, y: 0, w: 92, h: 52, bg: CORAL, text: "Ulang ✓", fg: "#FFFFFF", fs: 13, r: 12, to: 2 },
      ],
    },
  ]);

  buildSelectorSet(930, 468, 288, 48, "Selector/Tajwid (U3: 48dp • Bagus Sekali / Baik / Latihan)", "Tajwid", "comp_tajwid", [
    {
      val: "BagusSekali",
      items: [
        { x: 0, y: 0, w: 126, h: 48, bg: EMERALD_DEEP, text: "Bagus Sekali ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 10, to: 0 },
        { x: 134, y: 0, w: 68, h: 48, bg: SOFT_GRAY, text: "Baik", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 1 },
        { x: 210, y: 0, w: 78, h: 48, bg: SOFT_GRAY, text: "Latihan", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 2 },
      ],
    },
    {
      val: "Baik",
      items: [
        { x: 0, y: 0, w: 126, h: 48, bg: SOFT_GRAY, text: "Bagus Sekali", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 0 },
        { x: 134, y: 0, w: 68, h: 48, bg: EMERALD_DEEP, text: "Baik ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 10, to: 1 },
        { x: 210, y: 0, w: 78, h: 48, bg: SOFT_GRAY, text: "Latihan", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 2 },
      ],
    },
    {
      val: "Latihan",
      items: [
        { x: 0, y: 0, w: 126, h: 48, bg: SOFT_GRAY, text: "Bagus Sekali", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 0 },
        { x: 134, y: 0, w: 68, h: 48, bg: SOFT_GRAY, text: "Baik", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 1 },
        { x: 210, y: 0, w: 78, h: 48, bg: EMERALD_DEEP, text: "Latihan ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 10, to: 2 },
      ],
    },
  ]);

  buildSelectorSet(930, 706, 288, 54, "Selector/NilaiJunior (S2: 54dp • Lancar | Dibantu | Ulang)", "NilaiJr", "comp_nilai_junior", [
    {
      val: "Lancar",
      items: [
        { x: 0, y: 0, w: 92, h: 54, bg: GREEN_CTA, text: "Lancar ✓", fg: "#FFFFFF", fs: 13, r: 12, to: 0 },
        { x: 98, y: 0, w: 92, h: 54, bg: SOFT_GOLD, text: "Dibantu", fg: AMBER_TEXT, fs: 13, r: 12, to: 1 },
        { x: 196, y: 0, w: 92, h: 54, bg: SOFT_CORAL, text: "Ulang", fg: CORAL_TEXT, fs: 13, r: 12, to: 2 },
      ],
    },
    {
      val: "Dibantu",
      items: [
        { x: 0, y: 0, w: 92, h: 54, bg: SOFT_EMERALD, text: "Lancar", fg: GREEN_TEXT, fs: 13, r: 12, to: 0 },
        { x: 98, y: 0, w: 92, h: 54, bg: GOLD_FAB, text: "Dibantu ✓", fg: TEXT_DARK, fs: 13, r: 12, to: 1 },
        { x: 196, y: 0, w: 92, h: 54, bg: SOFT_CORAL, text: "Ulang", fg: CORAL_TEXT, fs: 13, r: 12, to: 2 },
      ],
    },
    {
      val: "Ulang",
      items: [
        { x: 0, y: 0, w: 92, h: 54, bg: SOFT_EMERALD, text: "Lancar", fg: GREEN_TEXT, fs: 13, r: 12, to: 0 },
        { x: 98, y: 0, w: 92, h: 54, bg: SOFT_GOLD, text: "Dibantu", fg: AMBER_TEXT, fs: 13, r: 12, to: 1 },
        { x: 196, y: 0, w: 92, h: 54, bg: CORAL, text: "Ulang ✓", fg: "#FFFFFF", fs: 13, r: 12, to: 2 },
      ],
    },
  ]);

  buildSelectorSet(930, 962, 288, 48, "Selector/MateriJunior (S2: 48dp • Iqro | Doa | Sholat)", "MateriJr", "comp_materi_junior", [
    {
      val: "Iqro",
      items: [
        { x: 0, y: 0, w: 102, h: 48, bg: EMERALD_DEEP, text: "Iqro/Jilid ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 10, to: 0 },
        { x: 110, y: 0, w: 96, h: 48, bg: SOFT_GRAY, text: "Doa Harian", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 1 },
        { x: 214, y: 0, w: 74, h: 48, bg: SOFT_GRAY, text: "Sholat", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 2 },
      ],
    },
    {
      val: "Doa",
      items: [
        { x: 0, y: 0, w: 102, h: 48, bg: SOFT_GRAY, text: "Iqro/Jilid", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 0 },
        { x: 110, y: 0, w: 96, h: 48, bg: EMERALD_DEEP, text: "Doa ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 10, to: 1 },
        { x: 214, y: 0, w: 74, h: 48, bg: SOFT_GRAY, text: "Sholat", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 2 },
      ],
    },
    {
      val: "Sholat",
      items: [
        { x: 0, y: 0, w: 102, h: 48, bg: SOFT_GRAY, text: "Iqro/Jilid", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 0 },
        { x: 110, y: 0, w: 96, h: 48, bg: SOFT_GRAY, text: "Doa Harian", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 1 },
        { x: 214, y: 0, w: 74, h: 48, bg: EMERALD_DEEP, text: "Sholat ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 10, to: 2 },
      ],
    },
  ]);

  buildSelectorSet(930, 1200, 320, 54, "Selector/TabDataMaster (A2: 48dp • Santri | Guru & Kelas)", "Master", "comp_tab_data_master", [
    {
      val: "Santri",
      containerProps: { fill: SOFT_EMERALD, cornerRadius: 12 },
      items: [
        { x: 3, y: 3, w: 155, h: 48, bg: EMERALD_DEEP, text: "Santri (10) ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 9, to: 0 },
        { x: 162, y: 3, w: 155, h: 48, bg: SOFT_EMERALD, text: "Guru & Kelas (4)", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 1 },
      ],
    },
    {
      val: "Guru",
      containerProps: { fill: SOFT_EMERALD, cornerRadius: 12 },
      items: [
        { x: 3, y: 3, w: 155, h: 48, bg: SOFT_EMERALD, text: "Santri (10)", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 0 },
        { x: 162, y: 3, w: 155, h: 48, bg: EMERALD_DEEP, text: "Guru & Kelas (4) ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 9, to: 1 },
      ],
    },
  ]);

  buildSelectorSet(930, 1394, 288, 48, "Stepper/AyatRentang (U3: 48dp • Ayat Custom)", "Ayat", "comp_ayat_stepper", [
    {
      val: "Default",
      items: [
        { x: 0, y: 0, w: 48, h: 48, bg: SOFT_GRAY, text: "-1", fg: TEXT_DARK, fs: 13, weight: "Bold", r: 10, to: 1 },
        { x: 56, y: 0, w: 176, h: 48, bg: SOFT_BLUE, text: "Ayat 11 s/d 20", fg: INFO_BLUE, fs: 13, weight: "Bold", r: 10, to: 0 },
        { x: 240, y: 0, w: 48, h: 48, bg: SOFT_GRAY, text: "+1", fg: TEXT_DARK, fs: 13, weight: "Bold", r: 10, to: 1 },
      ],
    },
    {
      val: "Ubah",
      items: [
        { x: 0, y: 0, w: 48, h: 48, bg: SOFT_BLUE, text: "-1", fg: INFO_BLUE, fs: 13, weight: "Bold", r: 10, to: 0 },
        { x: 56, y: 0, w: 176, h: 48, bg: SOFT_EMERALD, text: "Ayat 11 s/d 17 ✓", fg: GREEN_TEXT, fs: 13, weight: "Bold", r: 10, to: 0 },
        { x: 240, y: 0, w: 48, h: 48, bg: SOFT_BLUE, text: "+1", fg: INFO_BLUE, fs: 13, weight: "Bold", r: 10, to: 0 },
      ],
    },
  ]);

  // --- SECTION 2: COL M3 (x = 1300) ---
  buildSelectorSet(1300, 218, 320, 54, "Selector/KategoriBacaan (D7: 48dp • 4 Kategori)", "KatBac", "comp_kategori_bacaan", [
    {
      val: "Hafalan",
      containerProps: { fill: SOFT_EMERALD, cornerRadius: 12 },
      items: [
        { x: 3, y: 3, w: 63, h: 48, bg: SOFT_EMERALD, text: "Iqro", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 1 },
        { x: 70, y: 3, w: 83, h: 48, bg: SOFT_EMERALD, text: "Tadarus", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 2 },
        { x: 157, y: 3, w: 96, h: 48, bg: EMERALD_DEEP, text: "Hafalan ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 9, to: 0 },
        { x: 257, y: 3, w: 60, h: 48, bg: SOFT_EMERALD, text: "Doa", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 3 },
      ],
    },
    {
      val: "Iqro",
      containerProps: { fill: SOFT_EMERALD, cornerRadius: 12 },
      items: [
        { x: 3, y: 3, w: 63, h: 48, bg: EMERALD_DEEP, text: "Iqro ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 9, to: 1 },
        { x: 70, y: 3, w: 83, h: 48, bg: SOFT_EMERALD, text: "Tadarus", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 2 },
        { x: 157, y: 3, w: 96, h: 48, bg: SOFT_EMERALD, text: "Hafalan", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 0 },
        { x: 257, y: 3, w: 60, h: 48, bg: SOFT_EMERALD, text: "Doa", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 3 },
      ],
    },
    {
      val: "Tadarus",
      containerProps: { fill: SOFT_EMERALD, cornerRadius: 12 },
      items: [
        { x: 3, y: 3, w: 63, h: 48, bg: SOFT_EMERALD, text: "Iqro", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 1 },
        { x: 70, y: 3, w: 83, h: 48, bg: EMERALD_DEEP, text: "Tadarus ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 9, to: 2 },
        { x: 157, y: 3, w: 96, h: 48, bg: SOFT_EMERALD, text: "Hafalan", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 0 },
        { x: 257, y: 3, w: 60, h: 48, bg: SOFT_EMERALD, text: "Doa", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 3 },
      ],
    },
    {
      val: "Doa",
      containerProps: { fill: SOFT_EMERALD, cornerRadius: 12 },
      items: [
        { x: 3, y: 3, w: 63, h: 48, bg: SOFT_EMERALD, text: "Iqro", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 1 },
        { x: 70, y: 3, w: 83, h: 48, bg: SOFT_EMERALD, text: "Tadarus", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 2 },
        { x: 157, y: 3, w: 96, h: 48, bg: SOFT_EMERALD, text: "Hafalan", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 0 },
        { x: 257, y: 3, w: 60, h: 48, bg: EMERALD_DEEP, text: "Doa ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 9, to: 3 },
      ],
    },
  ]);

  buildSelectorSet(1300, 536, 288, 48, "Selector/KategoriInfaq (D2: 48dp • Biasa | Subsidi | Gratis)", "KatInfaq", "comp_kategori_infaq", [
    {
      val: "Biasa",
      items: [
        { x: 0, y: 0, w: 92, h: 48, bg: EMERALD_DEEP, text: "Biasa ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 10, to: 0 },
        { x: 98, y: 0, w: 92, h: 48, bg: SOFT_GRAY, text: "Subsidi", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 1 },
        { x: 196, y: 0, w: 92, h: 48, bg: SOFT_GRAY, text: "Gratis", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 2 },
      ],
    },
    {
      val: "Subsidi",
      items: [
        { x: 0, y: 0, w: 92, h: 48, bg: SOFT_GRAY, text: "Biasa", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 0 },
        { x: 98, y: 0, w: 92, h: 48, bg: GOLD_FAB, text: "Subsidi ✓", fg: TEXT_DARK, fs: 12.5, weight: "Bold", r: 10, to: 1 },
        { x: 196, y: 0, w: 92, h: 48, bg: SOFT_GRAY, text: "Gratis", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 2 },
      ],
    },
    {
      val: "Gratis",
      items: [
        { x: 0, y: 0, w: 92, h: 48, bg: SOFT_GRAY, text: "Biasa", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 0 },
        { x: 98, y: 0, w: 92, h: 48, bg: SOFT_GRAY, text: "Subsidi", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 1 },
        { x: 196, y: 0, w: 92, h: 48, bg: GREEN_CTA, text: "Gratis ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 10, to: 2 },
      ],
    },
  ]);

  buildSelectorSet(1300, 774, 288, 48, "Selector/BulanInfaq (D2: 48dp • Bulan Ini | Depan)", "MulaiBln", "comp_bulan_infaq", [
    {
      val: "BulanIni",
      items: [
        { x: 0, y: 0, w: 140, h: 48, bg: SOFT_EMERALD, text: "Tagih Bulan Ini ✓", fg: GREEN_TEXT, fs: 12.5, weight: "Bold", r: 10, to: 0 },
        { x: 148, y: 0, w: 140, h: 48, bg: SOFT_GRAY, text: "Bulan Depan", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 1 },
      ],
    },
    {
      val: "BulanDepan",
      items: [
        { x: 0, y: 0, w: 140, h: 48, bg: SOFT_GRAY, text: "Tagih Bulan Ini", fg: TEXT_DARK, fs: 12.5, weight: "SemiBold", r: 10, to: 0 },
        { x: 148, y: 0, w: 140, h: 48, bg: SOFT_EMERALD, text: "Bulan Depan ✓", fg: GREEN_TEXT, fs: 12.5, weight: "Bold", r: 10, to: 1 },
      ],
    },
  ]);

  buildSelectorSet(1300, 956, 288, 48, "Selector/KasJenis (D4: 48dp • Uang Masuk | Belanja)", "KasJns", "comp_kas_jenis", [
    {
      val: "Belanja",
      items: [
        { x: 0, y: 0, w: 138, h: 48, bg: SOFT_EMERALD, text: "Uang Masuk", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 10, to: 1 },
        { x: 150, y: 0, w: 138, h: 48, bg: CORAL, text: "Uang Belanja ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 10, to: 0 },
      ],
    },
    {
      val: "Masuk",
      items: [
        { x: 0, y: 0, w: 138, h: 48, bg: GREEN_CTA, text: "Uang Masuk ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 10, to: 1 },
        { x: 150, y: 0, w: 138, h: 48, bg: SOFT_CORAL, text: "Uang Belanja", fg: CORAL_TEXT, fs: 12.5, weight: "SemiBold", r: 10, to: 0 },
      ],
    },
  ]);

  buildSelectorSet(1300, 1138, 288, 48, "Selector/NilaiEdit (D8: 48dp • Ubah Nilai Catatan)", "NilaiEdit", "comp_nilai_edit", [
    {
      val: "Lancar",
      items: [
        { x: 0, y: 0, w: 90, h: 48, bg: GREEN_CTA, text: "Lancar ✓", fg: "#FFFFFF", fs: 12.5, r: 10, to: 0 },
        { x: 98, y: 0, w: 90, h: 48, bg: SOFT_GOLD, text: "Cukup", fg: AMBER_TEXT, fs: 12.5, r: 10, to: 1 },
        { x: 196, y: 0, w: 92, h: 48, bg: SOFT_CORAL, text: "Ulang", fg: CORAL_TEXT, fs: 12.5, r: 10, to: 2 },
      ],
    },
    {
      val: "Cukup",
      items: [
        { x: 0, y: 0, w: 90, h: 48, bg: SOFT_EMERALD, text: "Lancar", fg: GREEN_TEXT, fs: 12.5, r: 10, to: 0 },
        { x: 98, y: 0, w: 90, h: 48, bg: GOLD_FAB, text: "Cukup ✓", fg: TEXT_DARK, fs: 12.5, r: 10, to: 1 },
        { x: 196, y: 0, w: 92, h: 48, bg: SOFT_CORAL, text: "Ulang", fg: CORAL_TEXT, fs: 12.5, r: 10, to: 2 },
      ],
    },
    {
      val: "Ulang",
      items: [
        { x: 0, y: 0, w: 90, h: 48, bg: SOFT_EMERALD, text: "Lancar", fg: GREEN_TEXT, fs: 12.5, r: 10, to: 0 },
        { x: 98, y: 0, w: 90, h: 48, bg: SOFT_GOLD, text: "Cukup", fg: AMBER_TEXT, fs: 12.5, r: 10, to: 1 },
        { x: 196, y: 0, w: 92, h: 48, bg: CORAL, text: "Ulang ✓", fg: "#FFFFFF", fs: 12.5, r: 10, to: 2 },
      ],
    },
  ]);

  buildSelectorSet(1300, 1376, 320, 54, "Chip/SwitchAnakWali (W2: 48dp • Kakak-Beradik)", "AnakWali", "comp_switch_anak_wali", [
    {
      val: "Raka",
      containerProps: { fill: SOFT_EMERALD, cornerRadius: 12 },
      items: [
        { x: 3, y: 3, w: 155, h: 48, bg: EMERALD_DEEP, text: "Raka Pratama ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 9, to: 0 },
        { x: 162, y: 3, w: 155, h: 48, bg: SOFT_EMERALD, text: "Nisa Azzahra", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 1 },
      ],
    },
    {
      val: "Nisa",
      containerProps: { fill: SOFT_EMERALD, cornerRadius: 12 },
      items: [
        { x: 3, y: 3, w: 155, h: 48, bg: SOFT_EMERALD, text: "Raka Pratama", fg: GREEN_TEXT, fs: 12.5, weight: "SemiBold", r: 9, to: 0 },
        { x: 162, y: 3, w: 155, h: 48, bg: EMERALD_DEEP, text: "Nisa Azzahra ✓", fg: "#FFFFFF", fs: 12.5, weight: "Bold", r: 9, to: 1 },
      ],
    },
  ]);

  // --- SECTION 3: OVERLAY FEEDBACK, KONFIRMASI & STATUS SINKRONISASI (12 Overlays!) ---
  function makeOverlay(x, y, h, ovTag, badgeText, badgeBg, badgeFg, title, bodyText, btnLabel, btnBg, btnFg, secLabel = null, secTag = null, iconKind = null) {
    const ov = b.frame(undefined, x, y, 320, h, { fill: BG_CARD, cornerRadius: 20, effects: SHADOW_OV }, ovTag, ovTag);
    if (iconKind) {
      b.pill(ov, 20, 18, 224, 28, badgeBg, badgeText, badgeFg, 12, "Bold", { cornerRadius: 8, name: "BadgeStatusInfo" });
      b.iconBadge(ov, 260, 14, 38, badgeBg, iconKind, badgeFg);
    } else {
      b.pill(ov, 20, 18, 224, 28, badgeBg, badgeText, badgeFg, 12, "Bold", { cornerRadius: 8, name: "BadgeStatusInfo" });
    }
    b.txt(ov, 20, 56, title, { fontStyle: "Bold", fontSize: 15.5, fill: TEXT_DARK }, 280);
    b.txt(ov, 20, 86, bodyText, { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED }, 280);
    if (secLabel) {
      b.pill(ov, 20, h - 116, 280, 48, btnBg, btnLabel, btnFg, 13, "Bold", { cornerRadius: 12 }, secTag);
      const cls = b.pill(ov, 20, h - 60, 280, 48, SOFT_GRAY, secLabel, TEXT_DARK, 12.5, "Bold", { cornerRadius: 12 }, `${ovTag}_close`);
      b.add("proto.interaction.add", { id: cls, trigger: { type: "onClick" }, action: { type: "closeOverlay" } });
    } else {
      const cls = b.pill(ov, 20, h - 64, 280, 48, btnBg, btnLabel, btnFg, 13, "Bold", { cornerRadius: 12 }, `${ovTag}_close`);
      b.add("proto.interaction.add", { id: cls, trigger: { type: "onClick" }, action: { type: "closeOverlay" } });
    }
    return ov;
  }

  makeOverlay(1690, 190, 260, "ov_wa_reminder", "Menyiapkan Pesan WA", SOFT_EMERALD, GREEN_TEXT, "Kirim Pengingat Infaq?", "2 wali belum bayar (Nisa & Ayu). Pesan sopan otomatis siap dikirim.", "Buka WhatsApp Sekarang ✓", GREEN_CTA, "#FFFFFF", "Tutup", "ov_wa_open");
  makeOverlay(1690, 470, 234, "ov_piagam_pdf", "Piagam Tersimpan", SOFT_BLUE, INFO_BLUE, "File PDF Siap Dicetak ✓", "Piagam Raka Pratama disimpan di folder Download HP dan siap dicetak.", "Mengerti, Tutup", EMERALD_DEEP, "#FFFFFF", null, null, "rosette");
  makeOverlay(1690, 724, 234, "ov_qris_galeri", "QRIS Disimpan", SOFT_EMERALD, GREEN_TEXT, "QRIS Disimpan ke Galeri ✓", "Buka GoPay, DANA, OVO, atau M-Banking lalu pilih gambar QRIS dari Galeri.", "Tutup", EMERALD_DEEP, "#FFFFFF");
  makeOverlay(1690, 978, 240, "ov_bukti_wa", "Membuka WhatsApp", SOFT_EMERALD, GREEN_TEXT, "Siap Chat Bendahara TPQ", "Nomor Bendahara & nominal Rp 200.002 sudah disiapkan. Lampirkan foto bukti.", "Oke, Lanjut ke WA ✓", GREEN_CTA, "#FFFFFF");
  makeOverlay(1690, 1238, 276, "ov_confirm_lulus", "Konfirmasi Data Santri", SOFT_GOLD, AMBER_TEXT, "Pindahkan ke Daftar Lulus?", "Catatan hafalan & infaq Raka tetap tersimpan aman di Arsip Alumni, hanya tidak ditagih lagi.", "Ya, Pindahkan ke Lulus", CORAL, "#FFFFFF", "Batal, Tetap Aktif", "ov_lulus_ok", "users");
  makeOverlay(1690, 1534, 288, "ov_guru_tarif", "Data Pengajar & Tarif", SOFT_BLUE, INFO_BLUE, "Guru, Kelas & Tarif Standar", "Pengajar: Ust. Hasan, Fajar, Ali (Teras 16:00). Infaq standar: Rp 100.000/bln • TTD Kepala: Aktif ✓.", "Tambah / Atur Guru & Jadwal →", EMERALD_DEEP, "#FFFFFF", "Tutup", "ov_guru_add", "calendar");

  makeOverlay(2040, 190, 260, "ov_pin_ok", "Keamanan Bendahara", SOFT_EMERALD, GREEN_TEXT, "PIN / Sidik Jari Benar ✓", "Halaman keuangan TPQ terbuka dengan aman.", "Buka Buku Kas (A4)", EMERALD_DEEP, "#FFFFFF", "Tutup", "ov_pin_goto_a4", "shield_check");
  makeOverlay(2040, 470, 234, "ov_scan_qris", "Uji Kecocokan QRIS", SOFT_BLUE, INFO_BLUE, "Pindai Ulang Gambar QRIS", "Pilih foto stiker QRIS resmi TPQ dari galeri HP untuk menguji bank.", "Pilih dari Galeri", INFO_BLUE, "#FFFFFF");
  makeOverlay(2040, 724, 234, "ov_aksi_ok", "Berhasil Diproses", SOFT_EMERALD, GREEN_TEXT, "Tindakan Berhasil ✓", "Perubahan tersimpan aman dan teks laporan disalin otomatis ke HP Anda.", "Siap, Tutup", GREEN_CTA, "#FFFFFF");
  makeOverlay(2040, 978, 276, "ov_confirm_restore", "Peringatan Timpa Data", SOFT_CORAL, CORAL_TEXT, "Pulihkan Data dari Cadangan?", "Aplikasi menyimpan cadangan hari ini dulu sebelum menimpa dengan file lama pilihan Anda.", "Ya, Pulihkan Aman ✓", GREEN_CTA, "#FFFFFF", "Batal, Periksa Lagi", "ov_restore_ok", "shield_check");
  makeOverlay(2040, 1274, 276, "ov_sync_status", "Proses Antar-HP • Offline", SOFT_BLUE, INFO_BLUE, "Menunggu HP Ustadz Terdekat", "Tanpa kuota internet: dekatkan HP Pembantu ke HP Ustadz di menu Periksa Pembantu.", "Tampilkan di Layar Ustadz →", EMERALD_DEEP, "#FFFFFF", "Tutup, Antre Aman", "ov_sync_goto_u4", "sync");
  makeOverlay(2040, 1570, 288, "ov_rapor_web_gas", "Rapor Web Gratis (Rp0)", SOFT_EMERALD, GREEN_TEXT, "Link Rapor Privat & Token", "1-klik Salin Template Google Sheet + Token privat aktif (#token=16+ huruf). Putar token kapan saja.", "Pratinjau Pintu Wali (D9) →", GREEN_CTA, "#FFFFFF", "Putar Token Baru & Tutup", "ov_web_goto_d9", "shield_check");

  b.flushTokenBinds(allIds);
  return b;
}

// =========================================================================
// PAGE 1: ROLE 1 — KEPALA / ADMIN / BENDAHARA TPQ (A1–A5)
// =========================================================================
function buildRole1Admin(allIds) {
  const b = new Builder();
  b.add("page.add", { name: "01 • Kepala / Admin / Bendahara TPQ" });
  b.add("page.setBackground", { color: BG_CANVAS });

  b.txt(undefined, 100, 28, "PERAN 1: Kepala / Admin / Bendahara TPQ", { fontStyle: "Bold", fontSize: 24, fill: TEXT_DARK });
  b.txt(undefined, 100, 62, "Tema Zamrud Pendidikan: Menu bawah konsisten di A1/A3/A4/A5, ikon vektor bermakna, pencarian cepat & teks ramah senior.", { fontStyle: "Regular", fontSize: 13.5, fill: TEXT_MUTED });
  b.pill(undefined, 100, 96, 540, 30, SOFT_EMERALD, "ALUR: BERANDA → KELOLA DATA → INFAQ → KAS → CADANGAN", GREEN_TEXT, 12, "Bold", { cornerRadius: 8, sizingH: "hug", padding: [0, 14, 0, 14], name: "BannerFlowHeader" });

  // A1 (now with Persistent Bottom Nav, iconBadges, and balanced Y height <= 638!)
  b.txt(undefined, COL_X[0], SCREEN_Y - 26, "A1 • Beranda Kepala TPQ", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const a1 = b.frame(undefined, COL_X[0], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "A1_Beranda_Kepala", "a1");
  b.rect(a1, 0, 0, 360, 220, { fill: EMERALD_DEEP });
  b.rect(a1, 0, 0, 360, 220, { fills: [{ type: "linearGradient", stops: [EMERALD_DEEP, EMERALD_MID], from: [0, 0], to: [1, 1] }] });
  b.vec(a1, 0, 0, 210, 220, "M0 0 L210 0 L90 220 L0 220 Z", { fill: EMERALD_DARK, opacity: 0.45 });
  b.avatar(a1, 294, 22, SOFT_GOLD, EMERALD_DEEP);
  b.frame(a1, 288, 16, 52, 52, { fill: null }, "AvatarHit_A1", "a1_avatar");
  const titleRow = b.frame(a1, 22, 22, 240, 24, { fill: null, layout: "horizontal", gap: 6, crossAlign: "center" });
  b.icon(titleRow, 0, 0, "rosette", GOLD_FAB, 1.8);
  b.txt(titleRow, 0, 0, "TPQ AL-IKHLAS", { fontStyle: "Bold", fontSize: 12.5, fill: GOLD_FAB });
  b.txt(a1, 22, 48, "Assalamu'alaikum,\nUstadz Ahmad", { fontStyle: "Bold", fontSize: 21, fill: "#FFFFFF" }, 256);
  b.txt(a1, 22, 108, "Ringkasan Hari Ini • 2 Des 2026", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_ON_HEADER_SUB });

  const a1Body = b.frame(a1, 0, 134, 360, 626, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });
  const stats = [
    ["Anak Hadir", "10 dari 10", GREEN_TEXT, SOFT_EMERALD],
    ["Sudah Mengaji", "10 Anak", INFO_BLUE, SOFT_BLUE],
    ["Infaq Lunas", "8 dari 10", AMBER_TEXT, SOFT_GOLD],
    ["Kelas Kosong", "1 Kelas!", CORAL_TEXT, SOFT_CORAL],
  ];
  stats.forEach(([lbl, val, fg, bg], i) => {
    const box = b.frame(a1Body, 20 + (i % 2) * 166, 12 + Math.floor(i / 2) * 78, 154, 70, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
    b.txt(box, 12, 8, lbl, { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_MUTED });
    b.pill(box, 12, 34, 130, 28, bg, val, fg, 12.5, "Bold", { cornerRadius: 8, name: "StatusStatPill" });
  });

  const alertK = b.frame(a1Body, 20, 172, 320, 60, { fill: SOFT_GOLD, cornerRadius: 14, stroke: GOLD_FAB, strokeWeight: 1.5 }, "AlertKelas", "a1_alert");
  b.txt(alertK, 14, 9, "Ust. Hasan Izin Hari Ini (16:00)", { fontStyle: "Bold", fontSize: 13, fill: AMBER_TEXT });
  b.txt(alertK, 14, 33, "Ketuk di sini untuk pilih guru pengganti →", { fontStyle: "SemiBold", fontSize: 12.5, fill: INFO_BLUE });

  const menus = [
    ["Data Anak & Guru", "Tambah santri & ambil Kontak HP", "a1_m_data", "users", SOFT_BLUE, INFO_BLUE],
    ["Tagihan Infaq & Transfer", "Pengingat WA & tandai lunas", "a1_m_infaq", "wallet", SOFT_EMERALD, GREEN_TEXT],
    ["Buku Uang Kas TPQ", "Catat pemasukan & belanja TPQ", "a1_m_kas", "book", SOFT_GOLD, AMBER_TEXT],
    ["Jadwal, Libur & Cadangan", "Atur libur & simpan data aman", "a1_m_jadwal", "calendar", SOFT_BLUE, EMERALD_DEEP],
  ];
  menus.forEach(([ttl, sub, tag, ik, ibg, ifg], idx) => {
    const card = b.frame(a1Body, 20, 240 + idx * 67, 320, 60, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD }, `Menu_${ttl}`, tag);
    b.iconBadge(card, 12, 11, 38, ibg, ik, ifg);
    b.txt(card, 58, 9, ttl, { fontStyle: "Bold", fontSize: 14, fill: TEXT_DARK });
    b.txt(card, 58, 33, sub, { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED });
    b.txt(card, 294, 17, "→", { fontStyle: "Bold", fontSize: 17, fill: EMERALD_DEEP });
  });
  b.bottomNavLabeled(a1, allIds, "Beranda", "Catat Kas", "Cadangan", "a1_nav", "Kiri");

  // A2 (with TabDataMaster Santri|Guru&Kelas + Kelola Guru & Tarif + Quick Search!)
  b.txt(undefined, COL_X[1], SCREEN_Y - 26, "A2 • Data Anak, Guru & Tarif", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const a2 = b.frame(undefined, COL_X[1], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "A2_Data_Anak_Guru", "a2");
  b.headerPrimary(a2, allIds, "Data Anak & Guru", "10 Santri • 4 Pengajar • Infaq Std Rp100rb", 148, "a2_back");
  const a2Body = b.frame(a2, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  b.instance(a2Body, allIds.comp_tab_data_master, 20, 8);
  b.pill(a2Body, 20, 68, 154, 48, GREEN_CTA, "+ Tambah Anak Baru", "#FFFFFF", 12.5, "Bold", { cornerRadius: 12 }, "a2_add");
  b.pill(a2Body, 186, 68, 154, 48, SOFT_BLUE, "Kelola Guru & Tarif", INFO_BLUE, 12.5, "Bold", { cornerRadius: 12 }, "a2_guru_tarif");
  b.pill(a2Body, 20, 122, 154, 48, SOFT_GRAY, "Ambil File Excel", TEXT_DARK, 12.5, "Bold", { cornerRadius: 12 }, "a2_csv");
  b.pill(a2Body, 186, 122, 154, 48, SOFT_GOLD, "Kirim Pembantu", AMBER_TEXT, 12.5, "Bold", { cornerRadius: 12 }, "a2_mentor");

  const a2Search = b.frame(a2Body, 20, 178, 320, 48, { fill: BG_CARD, cornerRadius: 12, effects: SHADOW_CARD, stroke: BORDER_CARD, strokeWeight: 1 }, "SearchAnakA2", "a2_search");
  b.icon(a2Search, 14, 14, "search", TEXT_MUTED);
  b.txt(a2Search, 42, 13, "Cari nama anak, guru, atau no WA...", { fontStyle: "Regular", fontSize: 13, fill: TEXT_MUTED });

  const anakList = [
    ["Raka Pratama", "Bpk. Hendra • 0812-3456-7890", "Infaq Biasa", SOFT_EMERALD, GREEN_TEXT, "a2_child_1"],
    ["Nisa Azzahra", "Ibu Siti • Kakak-beradik", "Subsidi 50%", SOFT_GOLD, AMBER_TEXT, "a2_child_2"],
    ["Dimas Saputra", "Ibu Rina • Anak Yatim", "Gratis Infaq", SOFT_BLUE, INFO_BLUE, "a2_child_3"],
  ];
  anakList.forEach(([nm, sub, bd, bg, fg, cTag], i) => {
    const c = b.frame(a2Body, 20, 234 + i * 84, 320, 78, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD }, `Child_${nm}`, cTag);
    b.avatar(c, 14, 18, SOFT_BLUE, INFO_BLUE, nm[0]);
    b.txt(c, 66, 8, nm, { fontStyle: "Bold", fontSize: 14, fill: TEXT_DARK });
    b.txt(c, 66, 30, sub, { fontStyle: "Regular", fontSize: 12, fill: TEXT_MUTED });
    b.pill(c, 66, 50, 118, 22, bg, bd, fg, 12, "Bold", { cornerRadius: 8, name: "BadgeInfaqCat" });
  });
  b.pill(a2Body, 20, 492, 320, 50, EMERALD_DEEP, "Lanjut ke Tagihan Infaq →", "#FFFFFF", 13.5, "Bold", { cornerRadius: 14 }, "a2_next");

  // A3 (with Month Switcher + Buat Tagihan Bulan Baru + Persistent BottomNav Aktif=Tengah)
  b.txt(undefined, COL_X[2], SCREEN_Y - 26, "A3 • Tagihan Infaq & Cek Transfer", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const a3 = b.frame(undefined, COL_X[2], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "A3_Infaq_Bendahara", "a3");
  b.headerPrimary(a3, allIds, "Infaq Bulan Ini", "Desember 2026 • Lunas 8 dari 10", 148, "a3_back", "Lihat Kas", "a3_kas");
  const a3Body = b.frame(a3, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  b.pill(a3Body, 20, 8, 48, 48, BG_CARD, "<", EMERALD_DEEP, 15, "Bold", { cornerRadius: 12, stroke: BORDER_CARD, strokeWeight: 1 }, "a3_prev_bln");
  const blnLbl = b.frame(a3Body, 72, 8, 92, 48, { fill: SOFT_GRAY, cornerRadius: 12, layout: "horizontal", mainAlign: "center", crossAlign: "center" });
  b.txt(blnLbl, 0, 0, "Des 2026", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.pill(a3Body, 168, 8, 48, 48, BG_CARD, ">", EMERALD_DEEP, 15, "Bold", { cornerRadius: 12, stroke: BORDER_CARD, strokeWeight: 1 }, "a3_next_bln");
  b.pill(a3Body, 222, 8, 118, 48, SOFT_EMERALD, "+ Tagihan Baru", GREEN_TEXT, 12, "Bold", { cornerRadius: 12 }, "a3_gen_bill");

  b.pill(a3Body, 20, 62, 320, 48, GREEN_CTA, "Kirim Pengingat WA ke Orang Tua", "#FFFFFF", 13, "Bold", { cornerRadius: 14, effects: SHADOW_PILL }, "a3_send_wa");
  const srch = b.frame(a3Body, 20, 116, 186, 48, { fill: BG_CARD, cornerRadius: 12, effects: SHADOW_CARD, stroke: BORDER_CARD, strokeWeight: 1 }, "SearchTransfer", "a3_search");
  b.icon(srch, 10, 14, "search", TEXT_MUTED);
  b.txt(srch, 34, 14, "Kode unik (002)...", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_MUTED });
  b.pill(a3Body, 214, 116, 126, 48, SOFT_BLUE, "Tempel Bank", INFO_BLUE, 12.5, "Bold", { cornerRadius: 12 }, "a3_paste");

  const billRows = [
    ["Raka Pratama", "Rp 100.001", true],
    ["Nisa & Bima", "Gabungan Rp 200.002", false],
    ["Ayu Lestari", "Rp 100.004 • 2 Bln", false],
  ];
  billRows.forEach(([nm, sub, done], i) => {
    const r = b.frame(a3Body, 20, 172 + i * 76, 320, 70, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
    b.txt(r, 12, 10, nm, { fontStyle: "Bold", fontSize: 14, fill: TEXT_DARK });
    b.txt(r, 12, 36, sub, { fontStyle: "SemiBold", fontSize: 12.5, fill: done ? GREEN_TEXT : AMBER_TEXT });
    b.instance(r, allIds.comp_infaq_set, 176, 11, done ? { Status: "Lunas" } : null);
  });
  b.pill(a3Body, 20, 404, 320, 48, SOFT_GOLD, "Pengaturan QRIS & Uji Rp1.000", AMBER_TEXT, 12.5, "Bold", { cornerRadius: 12 }, "a3_qris");
  b.bottomNavLabeled(a3, allIds, "Beranda", "Catat Kas", "Cadangan", "a3_nav", "Tengah");

  // A4 (with Rekap Kas PDF/WA + Persistent BottomNav Aktif=Tengah)
  b.txt(undefined, COL_X[3], SCREEN_Y - 26, "A4 • Buku Kas & Kunci Halaman", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const a4 = b.frame(undefined, COL_X[3], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "A4_Kas_Kunci", "a4");
  b.headerPrimary(a4, allIds, "Uang Kas TPQ", "Total Uang Saat Ini: Rp 2.450.000", 148, "a4_back", "PIN Aktif", "a4_pin_badge", true);
  const a4Body = b.frame(a4, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  b.pill(a4Body, 20, 8, 154, 48, SOFT_EMERALD, "Masuk Rp1,2 Jt", GREEN_TEXT, 12.5, "Bold", { cornerRadius: 12 }, "a4_masuk_pill");
  b.pill(a4Body, 186, 8, 154, 48, SOFT_CORAL, "Keluar Rp350rb", CORAL_TEXT, 12.5, "Bold", { cornerRadius: 12 }, "a4_keluar_pill");
  b.pill(a4Body, 20, 62, 320, 48, GREEN_CTA, "+ Catat Uang Masuk / Belanja", "#FFFFFF", 13, "Bold", { cornerRadius: 14, effects: SHADOW_PILL }, "a4_add_kas");

  for (const [ttl, sub, nom, ok, iy] of [
    ["Infaq Raka Pratama", "Masuk saat ditandai Lunas", "+ Rp 100.001", true, 118],
    ["Kotak Amal Jumat", "Pemasukan kas umum", "+ Rp 250.000", true, 192],
    ["Beli 10 Buku Iqro", "Belanja perlengkapan mengaji", "- Rp 85.000", false, 266],
  ]) {
    const kr = b.frame(a4Body, 20, iy, 320, 68, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
    b.txt(kr, 14, 10, ttl, { fontStyle: "Bold", fontSize: 14, fill: TEXT_DARK });
    b.txt(kr, 14, 36, sub, { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED });
    b.txt(kr, 206, 22, nom, { fontStyle: "Bold", fontSize: 13, fill: ok ? GREEN_TEXT : CORAL_TEXT, textAlign: "right" }, 100);
  }
  const lockCard = b.frame(a4Body, 20, 342, 320, 76, { fill: SOFT_GOLD, cornerRadius: 14, stroke: GOLD_FAB, strokeWeight: 1.5 }, "LockCard", "a4_lock_card");
  b.txt(lockCard, 14, 9, "Keamanan Halaman Keuangan", { fontStyle: "Bold", fontSize: 13, fill: AMBER_TEXT });
  b.txt(lockCard, 14, 32, "Minta PIN / Sidik Jari saat HP dipinjam pengajar lain [AKTIF ✓]", { fontStyle: "Medium", fontSize: 12.5, fill: TEXT_DARK }, 292);
  b.pill(a4Body, 20, 426, 166, 48, SOFT_BLUE, "Rekap Kas PDF/WA", INFO_BLUE, 12.5, "Bold", { cornerRadius: 14 }, "a4_export_kas");
  b.pill(a4Body, 194, 426, 146, 48, EMERALD_DEEP, "Jadwal & Data →", "#FFFFFF", 12.5, "Bold", { cornerRadius: 14 }, "a4_next");
  b.bottomNavLabeled(a4, allIds, "Beranda", "Catat Kas", "Cadangan", "a4_nav", "Tengah");

  // A5 (Persistent BottomNav Aktif=Kanan!)
  b.txt(undefined, COL_X[4], SCREEN_Y - 26, "A5 • Jadwal, Libur & Cadangan", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const a5 = b.frame(undefined, COL_X[4], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "A5_Jadwal_Cadangan", "a5");
  b.headerPrimary(a5, allIds, "Jadwal & Cadangan", "Atur guru pengganti & simpan data aman", 148, "a5_back");
  const a5Body = b.frame(a5, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  b.instance(a5Body, allIds.comp_libur_set, 20, 10);
  const jCard = b.frame(a5Body, 20, 66, 320, 114, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD, stroke: CORAL, strokeWeight: 1.5 }, "JadwalAlert", "a5_pilih_pengganti");
  b.txt(jCard, 14, 10, "16:00 • Teras • Ust. Hasan Izin", { fontStyle: "Bold", fontSize: 13.5, fill: CORAL_TEXT });
  b.txt(jCard, 14, 33, "Pengganti Terpilih: Ustadz Fajar ✓", { fontStyle: "SemiBold", fontSize: 12.5, fill: GREEN_TEXT });
  b.pill(jCard, 14, 58, 292, 48, GREEN_CTA, "Pilih Pengganti & Kabari WA", "#FFFFFF", 12.5, "Bold", { cornerRadius: 12 });

  const bakCard = b.frame(a5Body, 20, 188, 320, 234, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(bakCard, 14, 12, "Simpan Cadangan Data Aman", { fontStyle: "Bold", fontSize: 14, fill: TEXT_DARK });
  b.txt(bakCard, 14, 36, "Jika HP rusak/ganti, data santri tetap aman.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED });
  b.pill(bakCard, 14, 64, 292, 48, EMERALD_DEEP, "Simpan File ke HP / WhatsApp", "#FFFFFF", 12.5, "Bold", { cornerRadius: 12 }, "a5_bak_hp");
  b.pill(bakCard, 14, 120, 292, 48, SOFT_BLUE, "Simpan ke Google Drive TPQ", INFO_BLUE, 12.5, "Bold", { cornerRadius: 12 }, "a5_bak_drive");
  b.txt(bakCard, 14, 178, "Catat 12 Kata Kunci di buku kas TPQ agar selalu bisa dipulihkan.", { fontStyle: "SemiBold", fontSize: 12.5, fill: AMBER_TEXT }, 292);

  b.pill(a5Body, 20, 432, 154, 48, SOFT_GRAY, "Atur Pesan WA", TEXT_DARK, 12.5, "Bold", { cornerRadius: 12 }, "a5_tpl_wa");
  b.pill(a5Body, 186, 432, 154, 48, SOFT_EMERALD, "Panduan Wali", GREEN_TEXT, 12.5, "Bold", { cornerRadius: 12 }, "a5_panduan_web");
  b.bottomNavLabeled(a5, allIds, "Beranda", "Catat Kas", "Cadangan", "a5_nav", "Kanan");

  b.flowArrow(COL_X[0] + 368, SCREEN_Y + 360, COL_X[1] - 8, "Kelola Anak");
  b.flowArrow(COL_X[1] + 368, SCREEN_Y + 360, COL_X[2] - 8, "Tagih & Lunas");
  b.flowArrow(COL_X[2] + 368, SCREEN_Y + 360, COL_X[3] - 8, "Catat Kas");
  b.flowArrow(COL_X[3] + 368, SCREEN_Y + 360, COL_X[4] - 8, "Jadwal & Backup");

  b.flushTokenBinds(allIds);
  return b;
}

// =========================================================================
// PAGE 2: ROLE 2 — USTADZ / USTADZAH PENYIMAK (U1–U5)
// =========================================================================
function buildRole2Ustadz(allIds) {
  const b = new Builder();
  b.add("page.add", { name: "02 • Ustadz / Ustadzah Penyimak" });
  b.add("page.setBackground", { color: BG_CANVAS });

  b.txt(undefined, 100, 28, "PERAN 2: Ustadz / Ustadzah Penyimak", { fontStyle: "Bold", fontSize: 24, fill: TEXT_DARK });
  b.txt(undefined, 100, 62, "Dirancang menyimak 1 tangan: menu bawah konsisten (U1 & U4), cari nama cepat di U1, & pratinjau aksara Arab di U3.", { fontStyle: "Regular", fontSize: 13.5, fill: TEXT_MUTED });
  b.pill(undefined, 100, 96, 620, 30, SOFT_EMERALD, "ALUR: ANTREAN SORE → ABSEN → CATAT NGAJI (< 10s) → CEK PEMBANTU → ULANG", GREEN_TEXT, 12, "Bold", { cornerRadius: 8, sizingH: "hug", padding: [0, 14, 0, 14], name: "BannerFlowHeader" });

  // U1 (with Quick Search + Perlu Ulang quick chip + consistent BottomBar Aktif=Kiri!)
  b.txt(undefined, COL_X[0], SCREEN_Y - 26, "U1 • Antrean Mengaji Sore", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const u1 = b.frame(undefined, COL_X[0], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "U1_Antrean_Sore", "u1");
  b.headerPrimary(u1, allIds, "Antrean Mengaji", "Sesi Sore • 16.00 WIB • Teras", 148, null, "Absen Kelas", "u1_absen");
  const u1Body = b.frame(u1, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  b.instance(u1Body, allIds.comp_tab_antrean, 20, 8);

  const u1Srch = b.frame(u1Body, 20, 70, 204, 48, { fill: BG_CARD, cornerRadius: 12, effects: SHADOW_CARD, stroke: BORDER_CARD, strokeWeight: 1 }, "SearchSantriU1", "u1_search");
  b.icon(u1Srch, 12, 14, "search", TEXT_MUTED);
  b.txt(u1Srch, 38, 13, "Cari nama santri...", { fontStyle: "Regular", fontSize: 13, fill: TEXT_MUTED });
  b.pill(u1Body, 232, 70, 108, 48, SOFT_GOLD, "Ulang (2) →", AMBER_TEXT, 12.5, "Bold", { cornerRadius: 12 }, "u1_murajaah");

  const queue = [
    ["Raka Pratama", "An-Naba' 1–10", "Setor", GREEN_CTA, "#FFFFFF", "u1_raka"],
    ["Dimas Saputra", "Ulang An-Nazi'at", "Ulang", SOFT_GOLD, AMBER_TEXT, "u1_dimas"],
    ["Bima Aditya", "Simak Kak Fajar", "Periksa", SOFT_BLUE, INFO_BLUE, "u1_bima"],
    ["Nisa Azzahra", "Iqro 5 Hal. 13", "Setor", GREEN_CTA, "#FFFFFF", "u1_nisa"],
  ];
  queue.forEach(([nm, sub, btn, bg, fg, tag], i) => {
    const qc = b.frame(u1Body, 20, 126 + i * 94, 320, 86, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD }, `Q_${nm}`, tag);
    b.avatar(qc, 14, 22, SOFT_BLUE, INFO_BLUE, nm[0]);
    b.txt(qc, 66, 13, nm, { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK });
    b.txt(qc, 66, 40, sub, { fontStyle: "Medium", fontSize: 12.5, fill: TEXT_MUTED });
    b.pill(qc, 224, 27, 82, 32, bg, btn, fg, 12.5, "Bold", { cornerRadius: 10, name: "BadgeQueueState" });
  });
  b.bottomNavLabeled(u1, allIds, "Antrean", "Mulai Simak", "Cek Kakak", "u1_nav", "Kiri");

  // U2
  b.txt(undefined, COL_X[1], SCREEN_Y - 26, "U2 • Absen Cepat 1 Kelas", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const u2 = b.frame(undefined, COL_X[1], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "U2_Absen_Cepat", "u2");
  b.headerWhite(u2, allIds, "Absen Sore Ini", "u2_back", "18/20", "u2_badge");
  b.pill(u2, 20, 72, 320, 44, SOFT_EMERALD, "Semua HADIR — ketuk yang berhalangan", GREEN_TEXT, 12.5, "Bold", { cornerRadius: 12, name: "BannerInfoAbsen" });
  for (const [nm, statusVal, iy] of [
    ["Raka Pratama", "Hadir", 128],
    ["Nisa Azzahra", "Hadir", 216],
    ["Dimas Saputra", "Izin", 304],
    ["Ayu Lestari", "Sakit", 392],
    ["Bima Aditya", "Alfa", 480],
  ]) {
    const r = b.frame(u2, 20, iy, 320, 78, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
    b.txt(r, 16, 26, nm, { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK });
    b.instance(r, allIds.comp_absen_set, 186, 15, statusVal === "Hadir" ? null : { Status: statusVal });
  }
  b.pill(u2, 20, 578, 320, 54, EMERALD_DEEP, "Simpan Absen & Kembali", "#FFFFFF", 13.5, "Bold", { cornerRadius: 16 }, "u2_save");

  // U3 (with authentic Arabic Surah snippet + interactive Stepper/AyatRentang!)
  b.txt(undefined, COL_X[2], SCREEN_Y - 26, "U3 • Catat Mengaji (1 Tangan)", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const u3 = b.frame(undefined, COL_X[2], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "U3_Catat_Mengaji", "u3");
  b.headerPrimary(u3, allIds, "Catat Mengaji", "Raka Pratama • Lanjutan dari kemarin", 148, "u3_back", "Ubah/Salah", "u3_undo");
  const u3Body = b.frame(u3, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  const mat = b.frame(u3Body, 20, 8, 320, 178, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD }, "MateriCard");
  const matTopHit = b.frame(mat, 0, 0, 320, 64, { fill: null }, "MateriTopHit", "u3_materi");
  b.txt(matTopHit, 16, 8, "Ketuk untuk ganti surat / jilid", { fontStyle: "Bold", fontSize: 12.5, fill: GREEN_TEXT });
  b.arabic(matTopHit, 184, 6, "عَمَّ يَتَسَاءَلُونَ", { fontStyle: "Bold", fontSize: 15.5, fill: EMERALD_DEEP }, 120);
  b.txt(matTopHit, 16, 34, "Hafalan Juz 30 • An-Naba'", { fontStyle: "Bold", fontSize: 15, fill: TEXT_DARK });
  b.instance(mat, allIds.comp_ayat_stepper, 16, 66);
  b.instance(mat, allIds.comp_porsi_ayat, 16, 122);

  const nil = b.frame(u3Body, 20, 192, 320, 180, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(nil, 16, 10, "Bagaimana Bacaannya?", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.instance(nil, allIds.comp_nilai_bacaan, 16, 34);
  b.txt(nil, 16, 92, "Nilai Tajwid:", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_MUTED });
  b.instance(nil, allIds.comp_tajwid, 16, 120);

  const rec = b.frame(u3Body, 20, 378, 320, 100, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(rec, 16, 8, "Pesan Wali: \"Sudah rapi, teruskan\"", { fontStyle: "Medium", fontSize: 12.5, fill: TEXT_DARK }, 288);
  b.instance(rec, allIds.comp_rekam_set, 16, 40);

  b.pill(u3Body, 20, 486, 320, 50, GREEN_CTA, "Simpan & Kabari Orang Tua WA", "#FFFFFF", 13.5, "Bold", { cornerRadius: 16, effects: SHADOW_PILL }, "u3_save");
  b.pill(u3Body, 20, 544, 320, 48, SOFT_BLUE, "Kirim Kartu Mengaji ke WA", INFO_BLUE, 12.5, "Bold", { cornerRadius: 12 }, "u3_media");

  // U4 (now with Persistent BottomBar Aktif=Kanan!)
  b.txt(undefined, COL_X[3], SCREEN_Y - 26, "U4 • Periksa Catatan Pembantu", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const u4 = b.frame(undefined, COL_X[3], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "U4_Periksa_Pembantu", "u4");
  b.headerPrimary(u4, allIds, "Periksa Catatan", "2 bacaan disimak oleh Santri Senior", 148, "u4_back");
  const u4Body = b.frame(u4, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  b.pill(u4Body, 20, 12, 320, 48, GOLD_FAB, "Terima File dari HP Pembantu", TEXT_DARK, 13, "Bold", { cornerRadius: 14 }, "u4_terima");
  const dr1 = b.frame(u4Body, 20, 70, 320, 168, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(dr1, 16, 12, "Bima Aditya • Iqro Jilid 3 Hal. 8", { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK });
  b.txt(dr1, 16, 40, "Disimak Kak Fajar • Lancar", { fontStyle: "SemiBold", fontSize: 13, fill: GREEN_TEXT });
  b.txt(dr1, 16, 66, "Catatan: Huruf tsa sudah jelas", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED });
  b.pill(dr1, 16, 102, 184, 48, GREEN_CTA, "Setujui & Kabari WA ✓", "#FFFFFF", 12.5, "Bold", { cornerRadius: 12 }, "u4_ok");
  b.pill(dr1, 210, 102, 94, 48, SOFT_CORAL, "Ubah", CORAL_TEXT, 12.5, "Bold", { cornerRadius: 12 }, "u4_edit");

  const dr2 = b.frame(u4Body, 20, 248, 320, 182, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD, stroke: GOLD_FAB, strokeWeight: 1.5 });
  b.pill(dr2, 16, 12, 224, 28, SOFT_GOLD, "Anak Baru Belum Terdaftar", AMBER_TEXT, 12, "Bold", { cornerRadius: 8, name: "BadgeNewStudent" });
  b.txt(dr2, 16, 48, "Zahra • Iqro Jilid 1 Hal. 2", { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK });
  b.txt(dr2, 16, 76, "Masukkan sebagai anak baru?", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED });
  b.pill(dr2, 16, 114, 138, 48, SOFT_GRAY, "Gabung Data", TEXT_DARK, 12.5, "Bold", { cornerRadius: 12 }, "u4_merge");
  b.pill(dr2, 166, 114, 138, 48, EMERALD_DEEP, "Tambah Baru ✓", "#FFFFFF", 12.5, "Bold", { cornerRadius: 12 }, "u4_add_new");
  b.bottomNavLabeled(u4, allIds, "Antrean", "Mulai Simak", "Cek Kakak", "u4_nav", "Kanan");

  // U5
  b.txt(undefined, COL_X[4], SCREEN_Y - 26, "U5 • Perlu Diulang & Koreksi", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const u5 = b.frame(undefined, COL_X[4], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "U5_Ulang_Koreksi", "u5");
  b.headerWhite(u5, allIds, "Perlu Diulang & Koreksi", "u5_back");

  const rpt = b.frame(u5, 20, 76, 320, 250, { fill: SOFT_GOLD, cornerRadius: 18, stroke: GOLD_FAB, strokeWeight: 1.5 });
  b.txt(rpt, 16, 12, "Surat Waktunya Diulang Hari Ini", { fontStyle: "Bold", fontSize: 13.5, fill: AMBER_TEXT });
  b.txt(rpt, 16, 37, "Agar hafalan anak tidak mudah lupa:", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_DARK });
  for (const [nm, info, py, tag] of [
    ["Dimas • An-Nazi'at", "7 hari belum diulang", 72, "u5_ulang_btn"],
    ["Raka • 'Abasa", "3 hari belum diulang", 156, "u5_raka_ulang"],
  ]) {
    const it = b.frame(rpt, 16, py, 288, 74, { fill: BG_CARD, cornerRadius: 12 });
    b.txt(it, 12, 11, nm, { fontStyle: "Bold", fontSize: 13.5, fill: TEXT_DARK });
    b.txt(it, 12, 39, info, { fontStyle: "SemiBold", fontSize: 12.5, fill: AMBER_TEXT });
    b.pill(it, 184, 13, 94, 48, GREEN_CTA, "Uji Ulang", "#FFFFFF", 12.5, "Bold", { cornerRadius: 10 }, tag);
  }

  const cor = b.frame(u5, 20, 342, 320, 268, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(cor, 16, 14, "Catatan Terakhir (Salah Pencet)", { fontStyle: "Bold", fontSize: 13.5, fill: TEXT_DARK });
  b.txt(cor, 16, 40, "Raka Pratama • An-Naba' 11–20", { fontStyle: "SemiBold", fontSize: 13, fill: INFO_BLUE });
  b.txt(cor, 16, 68, "Tenang: jika diubah/batal, nilai dan peta surat anak ikut diperbaiki.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED }, 288);
  b.pill(cor, 16, 136, 288, 48, SOFT_GRAY, "Ubah Catatan Ini", TEXT_DARK, 13, "Bold", { cornerRadius: 12 }, "u5_edit");
  b.pill(cor, 16, 196, 288, 48, SOFT_CORAL, "Batalkan Catatan (Salah Input)", CORAL_TEXT, 12.5, "Bold", { cornerRadius: 12 }, "u5_cancel");

  b.flowArrow(COL_X[0] + 368, SCREEN_Y + 360, COL_X[1] - 8, "Absen Dulu");
  b.flowArrow(COL_X[1] + 368, SCREEN_Y + 360, COL_X[2] - 8, "Simak Anak");
  b.flowArrow(COL_X[2] + 368, SCREEN_Y + 360, COL_X[3] - 8, "Cek Pembantu");
  b.flowArrow(COL_X[3] + 368, SCREEN_Y + 360, COL_X[4] - 8, "Ulang / Koreksi");

  b.flushTokenBinds(allIds);
  return b;
}

// =========================================================================
// PAGE 3: ROLE 3 — WALI SANTRI / ORANG TUA (W1–W4)
// =========================================================================
function buildRole3Wali(allIds) {
  const b = new Builder();
  b.add("page.add", { name: "03 • Wali Santri / Orang Tua" });
  b.add("page.setBackground", { color: BG_CANVAS });

  b.txt(undefined, 100, 28, "PERAN 3: Wali Santri / Orang Tua", { fontStyle: "Bold", fontSize: 24, fill: TEXT_DARK });
  b.txt(undefined, 100, 62, "Tanpa install aplikasi atau password; huruf isi lebih besar, aksara Arab jelas, & peta surat ramah buta warna.", { fontStyle: "Regular", fontSize: 13.5, fill: TEXT_MUTED });
  b.pill(undefined, 100, 96, 620, 30, SOFT_EMERALD, "ALUR: TERIMA PESAN WA → PINTU 4 ANGKA → RAPOR & PIAGAM → BAYAR INFAQ", GREEN_TEXT, 12, "Bold", { cornerRadius: 8, sizingH: "hug", padding: [0, 14, 0, 14], name: "BannerFlowHeader" });

  // W1 (WhatsApp preview header stays #075E54; embedded Kartu Mengaji card uses Emerald + Arabic script!)
  b.txt(undefined, COL_X[0], SCREEN_Y - 26, "W1 • Pesan WA Orang Tua", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const w1 = b.frame(undefined, COL_X[0], SCREEN_Y, 360, 760, { fill: "#ECE5DD", cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "W1_WhatsApp_Wali", "w1");
  b.rect(w1, 0, 0, 360, 68, { fill: "#075E54" });
  b.avatar(w1, 18, 13, BG_CARD, GREEN_TEXT, "T");
  b.txt(w1, 70, 14, "TPQ Al-Ikhlas (Ust. Sultan)", { fontStyle: "Bold", fontSize: 14, fill: "#FFFFFF" });
  b.txt(w1, 70, 38, "Laporan Mengaji Harian", { fontStyle: "Regular", fontSize: 12.5, fill: "#CBE8E2" });

  const waBubble = b.frame(w1, 18, 84, 316, 594, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  const pngCard = b.frame(waBubble, 12, 12, 292, 306, { fill: BG_SCREEN, cornerRadius: 14, stroke: BORDER_CARD, strokeWeight: 1, clip: true });
  b.rect(pngCard, 0, 0, 292, 68, { fill: EMERALD_DEEP });
  b.rect(pngCard, 0, 0, 292, 68, { fills: [{ type: "linearGradient", stops: [EMERALD_DEEP, EMERALD_MID], from: [0, 0], to: [1, 1] }] });
  b.txt(pngCard, 16, 12, "KARTU MENGAJI ANAK", { fontStyle: "Bold", fontSize: 12, fill: GOLD_FAB });
  b.txt(pngCard, 16, 34, "Raka Pratama • 2 Des 2026", { fontStyle: "Bold", fontSize: 14.5, fill: "#FFFFFF" });
  b.arabic(pngCard, 16, 78, "عَمَّ يَتَسَاءَلُونَ", { fontStyle: "Bold", fontSize: 16, fill: EMERALD_DEEP }, 260);
  b.txt(pngCard, 16, 108, "Surah An-Naba' Ayat 11–20", { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK });
  b.pill(pngCard, 16, 138, 210, 28, SOFT_EMERALD, "LANCAR • TAJWID BAGUS", GREEN_TEXT, 12, "Bold", { cornerRadius: 8, name: "BadgeCardNilai" });
  b.txt(pngCard, 16, 176, "Juz 30: 28 dari 37 Surat", { fontStyle: "Bold", fontSize: 13, fill: EMERALD_DEEP });
  b.rect(pngCard, 16, 204, 260, 10, { fill: SOFT_GRAY, cornerRadius: 5 });
  b.rect(pngCard, 16, 204, 198, 10, { fill: GREEN_CTA, cornerRadius: 5 });
  b.txt(pngCard, 16, 224, "Pesan Ustadz: Alhamdulillah lancar, bantu mengulang An-Nazi'at.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED }, 260);

  b.txt(waBubble, 14, 328, "Assalamu'alaikum Bapak/Ibu Hendra.\nKabar mengaji ananda Raka hari ini sudah siap. Ketuk tombol di bawah:", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_DARK }, 288);
  b.pill(waBubble, 14, 456, 288, 48, EMERALD_DEEP, "Buka Rapor (Tanpa Password)", "#FFFFFF", 13, "Bold", { cornerRadius: 12 }, "w1_open_rapor");
  b.pill(waBubble, 14, 514, 288, 48, SOFT_EMERALD, "Lihat Info Infaq Bulan Ini →", GREEN_TEXT, 13, "Bold", { cornerRadius: 12 }, "w1_open_infaq");

  // W2 (with Sibling Switcher Chip + Riwayat 3 Setoran Terakhir!)
  b.txt(undefined, COL_X[1], SCREEN_Y - 26, "W2 • Rapor Mengaji Anak", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const w2 = b.frame(undefined, COL_X[1], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "W2_Rapor_Anak", "w2");
  b.headerPrimary(w2, allIds, "Rapor Mengaji Anak", "Keluarga Bpk. Hendra • Aman 4 Angka HP ✓", 156, "w2_back");
  const w2Body = b.frame(w2, 0, 128, 360, 632, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  b.instance(w2Body, allIds.comp_switch_anak_wali, 20, 8);

  const sum = b.frame(w2Body, 20, 68, 320, 134, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(sum, 16, 10, "Pencapaian Juz 30 Saat Ini:", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_MUTED });
  b.txt(sum, 16, 32, "Hafalan: 28 / 37 Surat", { fontStyle: "Bold", fontSize: 15, fill: EMERALD_DEEP });
  b.rect(sum, 16, 62, 288, 10, { fill: SOFT_EMERALD, cornerRadius: 5 });
  b.rect(sum, 16, 62, 218, 10, { fill: GREEN_CTA, cornerRadius: 5 });
  b.txt(sum, 16, 82, "Hadir: 18 / 19 Hari • Tajwid: Bagus (B+)", { fontStyle: "Bold", fontSize: 12.5, fill: GREEN_TEXT });

  const histW2 = b.frame(w2Body, 20, 210, 320, 104, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(histW2, 16, 10, "Riwayat 3 Mengaji Terakhir:", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_DARK });
  b.txt(histW2, 16, 34, "• 2 Des: An-Naba' 11–20 — Lancar ✓", { fontStyle: "SemiBold", fontSize: 12, fill: GREEN_TEXT });
  b.txt(histW2, 16, 56, "• 1 Des: An-Naba' 1–10 — Lancar ✓", { fontStyle: "Regular", fontSize: 12, fill: TEXT_DARK });
  b.txt(histW2, 16, 78, "• 30 Nov: 'Abasa (Ulang) — Cukup", { fontStyle: "Regular", fontSize: 12, fill: AMBER_TEXT });

  const homeTip = b.frame(w2Body, 20, 322, 320, 102, { fill: SOFT_GOLD, cornerRadius: 16, stroke: GOLD_FAB, strokeWeight: 1.5 });
  b.txt(homeTip, 16, 10, "Bantu Anak Latihan di Rumah:", { fontStyle: "Bold", fontSize: 13, fill: AMBER_TEXT });
  b.txt(homeTip, 16, 36, "• Ulang An-Nazi'at & huruf Qaf", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  b.txt(homeTip, 16, 62, "Ust. Sultan: Semangat belajar bagus!", { fontStyle: "Medium", fontSize: 12.5, fill: AMBER_TEXT });

  b.pill(w2Body, 20, 434, 320, 50, EMERALD_DEEP, "Lihat Daftar Surat & Piagam →", "#FFFFFF", 13.5, "Bold", { cornerRadius: 14 }, "w2_next_map");
  b.pill(w2Body, 20, 492, 320, 50, GREEN_CTA, "Bayar Infaq Bulan Ini →", "#FFFFFF", 13.5, "Bold", { cornerRadius: 14, effects: SHADOW_PILL }, "w2_next_infaq");

  // W3 (with non-color symbol indicators ✓ / • / ! + Islamic rosette seal on Piagam!)
  b.txt(undefined, COL_X[2], SCREEN_Y - 26, "W3 • Peta Hafalan & Piagam", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const w3 = b.frame(undefined, COL_X[2], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "W3_Peta_Piagam", "w3");
  b.headerWhite(w3, allIds, "Daftar Hafalan & Piagam", "w3_back");

  const leg = b.frame(w3, 20, 72, 320, 76, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(leg, 14, 10, "Arti Warna & Simbol:", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_DARK });
  b.pill(leg, 12, 36, 94, 28, SOFT_EMERALD, "✓ Hafal", GREEN_TEXT, 12.5, "Bold", { cornerRadius: 8, name: "LegendHafal" });
  b.pill(leg, 112, 36, 96, 28, SOFT_GOLD, "• Dihafal", AMBER_TEXT, 12.5, "Bold", { cornerRadius: 8, name: "LegendProses" });
  b.pill(leg, 214, 36, 94, 28, SOFT_CORAL, "! Ulang", CORAL_TEXT, 12.5, "Bold", { cornerRadius: 8, name: "LegendUlang" });

  const sGrid = b.frame(w3, 20, 160, 320, 294, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(sGrid, 14, 10, "Surat Juz 30 (28 / 37 Lulus)", { fontStyle: "Bold", fontSize: 13.5, fill: TEXT_DARK });
  const wSurahs = [
    ["✓ An-Naba'", "ok"], ["! Nazi'at", "due"], ["! 'Abasa", "due"],
    ["! Takwir", "due"], ["• Infitar", "proc"], ["• Mutaf.", "proc"],
    ["✓ Insyiq.", "ok"], ["✓ Al-Buruj", "ok"], ["✓ At-Tariq", "ok"],
    ["✓ Al-A'la", "ok"], ["✓ Ghasy.", "ok"], ["✓ Al-Fajr", "ok"],
    ["✓ Balad", "ok"], ["✓ Syams", "ok"], ["✓ Al-Lail", "ok"],
  ];
  wSurahs.forEach(([nm, st], i) => {
    const bg = st === "ok" ? SOFT_EMERALD : st === "due" ? SOFT_CORAL : SOFT_GOLD;
    const fg = st === "ok" ? GREEN_TEXT : st === "due" ? CORAL_TEXT : AMBER_TEXT;
    b.pill(sGrid, 10 + (i % 3) * 101, 46 + Math.floor(i / 3) * 46, 98, 38, bg, nm, fg, 12, "Bold", { cornerRadius: 10, name: `SurahTile_${i}` });
  });

  const pgm = b.frame(w3, 20, 468, 320, 208, { fill: SOFT_GOLD, cornerRadius: 18, effects: SHADOW_CARD, stroke: GOLD_FAB, strokeWeight: 2 });
  b.iconBadge(pgm, 138, 12, 44, BG_CARD, "rosette", AMBER_TEXT);
  b.txt(pgm, 16, 62, "Piagam Penghargaan Anak", { fontStyle: "Bold", fontSize: 14, fill: EMERALD_DEEP, textAlign: "center" }, 288);
  b.txt(pgm, 16, 88, "Raka Pratama • Lulus Iqro 6", { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK, textAlign: "center" }, 288);
  b.txt(pgm, 16, 114, "TTD Ust. H. Ahmad (Kepala TPQ)", { fontStyle: "Regular", fontSize: 12, fill: TEXT_MUTED, textAlign: "center" }, 288);
  b.pill(pgm, 20, 144, 280, 48, EMERALD_DEEP, "Unduh / Lihat Piagam PDF", "#FFFFFF", 13, "Bold", { cornerRadius: 14 }, "w3_piagam");

  // W4
  b.txt(undefined, COL_X[3], SCREEN_Y - 26, "W4 • Bayar Infaq Bulanan", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const w4 = b.frame(undefined, COL_X[3], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "W4_Bayar_Infaq_Wali", "w4");
  b.headerPrimary(w4, allIds, "Bayar Infaq Bulanan", "TPQ Al-Ikhlas • Desember 2026", 148, "w4_back");
  const w4Body = b.frame(w4, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  const sumBayar = b.frame(w4Body, 20, 12, 320, 144, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(sumBayar, 16, 10, "Tagihan Keluarga (Raka & Nisa):", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_MUTED });
  b.txt(sumBayar, 16, 34, "Rp 200.002", { fontStyle: "Bold", fontSize: 26, fill: EMERALD_DEEP });
  b.frame(sumBayar, 16, 80, 288, 50, { fill: SOFT_GOLD, cornerRadius: 10 });
  b.txt(sumBayar, 24, 86, "Bayar tepat dengan angka 002 di belakang agar otomatis tercatat.", { fontStyle: "Bold", fontSize: 12.5, fill: AMBER_TEXT }, 272);

  const qrisBox = b.frame(w4Body, 20, 168, 320, 256, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(qrisBox, 20, 12, "Bayar Pakai QRIS di Bawah Ini", { fontStyle: "Bold", fontSize: 14, fill: TEXT_DARK, textAlign: "center" }, 280);
  const qr = b.frame(qrisBox, 92, 44, 136, 136, { fill: SOFT_GRAY, cornerRadius: 14, stroke: BORDER_CARD, strokeWeight: 1.5 });
  b.rect(qr, 18, 18, 36, 36, { fill: "none", stroke: EMERALD_DEEP, strokeWeight: 4, cornerRadius: 4 });
  b.rect(qr, 82, 18, 36, 36, { fill: "none", stroke: EMERALD_DEEP, strokeWeight: 4, cornerRadius: 4 });
  b.rect(qr, 18, 82, 36, 36, { fill: "none", stroke: EMERALD_DEEP, strokeWeight: 4, cornerRadius: 4 });
  b.rect(qr, 82, 82, 18, 18, { fill: EMERALD_DEEP, cornerRadius: 2 });
  b.rect(qr, 104, 104, 14, 14, { fill: GOLD_FAB, cornerRadius: 2 });
  b.pill(qrisBox, 28, 194, 264, 48, SOFT_BLUE, "Simpan Gambar QRIS", INFO_BLUE, 12.5, "Bold", { cornerRadius: 12 }, "w4_save_qris");

  b.pill(w4Body, 20, 438, 320, 56, GREEN_CTA, "Sudah Bayar? Kirim Bukti WA", "#FFFFFF", 13.5, "Bold", { cornerRadius: 16, effects: SHADOW_PILL }, "w4_send_bukti");
  b.txt(w4Body, 20, 504, "Bisa via GoPay, DANA, OVO, ShopeePay, atau semua M-Banking.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED, textAlign: "center" }, 320);

  b.flowArrow(COL_X[0] + 368, SCREEN_Y + 360, COL_X[1] - 8, "Klik Link WA");
  b.flowArrow(COL_X[1] + 368, SCREEN_Y + 360, COL_X[2] - 8, "Cek Surat");
  b.flowArrow(COL_X[2] + 368, SCREEN_Y + 360, COL_X[3] - 8, "Bayar Infaq");

  b.flushTokenBinds(allIds);
  return b;
}

// =========================================================================
// PAGE 4: ROLE 4 — SANTRI SENIOR / MENTOR SEBAYA (S1–S3)
// =========================================================================
function buildRole4Mentor(allIds) {
  const b = new Builder();
  b.add("page.add", { name: "04 • Santri Senior (Mentor Sebaya)" });
  b.add("page.setBackground", { color: BG_CANVAS });

  b.txt(undefined, 100, 28, "PERAN 4: Santri Senior (Kakak Pembantu / Mentor Sebaya)", { fontStyle: "Bold", fontSize: 24, fill: TEXT_DARK });
  b.txt(undefined, 100, 62, "Aman & bebas istilah rumit: hanya simak Iqro/Doa adik kelas, contoh aksara Iqro di S2, serta kirim antar-HP tanpa kuota (S3).", { fontStyle: "Regular", fontSize: 13.5, fill: TEXT_MUTED });
  b.pill(undefined, 100, 96, 540, 30, SOFT_EMERALD, "ALUR: TERIMA DAFTAR → SIMAK ADIK KELAS → KIRIM KE HP USTADZ", GREEN_TEXT, 12, "Bold", { cornerRadius: 8, sizingH: "hug", padding: [0, 14, 0, 14], name: "BannerFlowHeader" });

  // S1
  b.txt(undefined, COL_X[0], SCREEN_Y - 26, "S1 • Beranda Kakak Pembantu", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const s1 = b.frame(undefined, COL_X[0], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "S1_Beranda_Mentor", "s1");
  b.headerPrimary(s1, allIds, "Mode Pembantu", "Kak Fajar • Bantu Simak Adik Iqro", 150, null, "3 Catatan", "s1_send_btn");
  const s1Body = b.frame(s1, 0, 124, 360, 636, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  b.frame(s1Body, 20, 12, 320, 58, { fill: SOFT_GOLD, cornerRadius: 14, stroke: GOLD_FAB, strokeWeight: 1 });
  b.txt(s1Body, 32, 18, "Semua catatanmu diperiksa Ustadz dulu sebelum dikabarkan ke wali.", { fontStyle: "SemiBold", fontSize: 12.5, fill: AMBER_TEXT }, 296);
  b.pill(s1Body, 20, 80, 320, 48, SOFT_BLUE, "Perbarui Daftar Adik dari HP Ustadz", INFO_BLUE, 12.5, "Bold", { cornerRadius: 12 }, "s1_terima");

  for (const [i, [nm, sub, btn, tag]] of [
    ["Bima Aditya", "Iqro Jilid 3 Hal. 7", "Simak", "s1_bima"],
    ["Aisyah Putri", "Doa Masuk Masjid", "Simak", "s1_aisyah"],
    ["Fikri Ramadhan", "Iqro Jilid 2 Hal. 18", "Simak", "s1_fikri"],
  ].entries()) {
    const jc = b.frame(s1Body, 20, 140 + i * 96, 320, 84, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD }, `Jr_${nm}`, tag);
    b.avatar(jc, 14, 21, SOFT_CORAL, CORAL_TEXT, nm[0]);
    b.txt(jc, 66, 14, nm, { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK });
    b.txt(jc, 66, 40, sub, { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED });
    b.pill(jc, 230, 23, 76, 38, GREEN_CTA, btn, "#FFFFFF", 12.5, "Bold", { cornerRadius: 10, name: "BadgeActionCard" });
  }
  b.pill(s1Body, 20, 436, 320, 48, SOFT_GRAY, "+ Ada Adik Baru Belum di Daftar?", TEXT_DARK, 12.5, "Bold", { cornerRadius: 14 }, "s1_new_jr");
  b.pill(s1Body, 20, 496, 320, 54, EMERALD_DEEP, "Kirim Catatan ke HP Ustadz (3) →", "#FFFFFF", 13, "Bold", { cornerRadius: 16 }, "s1_kirim");

  // S2 (with Iqro Arabic script preview!)
  b.txt(undefined, COL_X[1], SCREEN_Y - 26, "S2 • Simak Adik Kelas", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const s2 = b.frame(undefined, COL_X[1], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "S2_Simak_Adik", "s2");
  b.headerPrimary(s2, allIds, "Simak Adik Kelas", "Bima Aditya • Iqro Jilid 3", 148, "s2_back");
  const s2Body = b.frame(s2, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  const jm = b.frame(s2Body, 20, 14, 320, 174, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(jm, 16, 12, "Pilih Materi Junior:", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_MUTED });
  b.instance(jm, allIds.comp_materi_junior, 16, 38);
  b.txt(jm, 16, 102, "Iqro Jilid 3 • Halaman 8", { fontStyle: "Bold", fontSize: 15, fill: TEXT_DARK });
  b.arabic(jm, 224, 96, "بَ تَ ثَ", { fontStyle: "Bold", fontSize: 18, fill: EMERALD_DEEP }, 80);
  b.txt(jm, 16, 134, "Otomatis lanjut dari Halaman 7 kemarin", { fontStyle: "SemiBold", fontSize: 12.5, fill: GREEN_TEXT });

  const jn = b.frame(s2Body, 20, 200, 320, 122, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(jn, 16, 12, "Penilaian Adik:", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.instance(jn, allIds.comp_nilai_junior, 16, 44);

  const jnote = b.frame(s2Body, 20, 334, 320, 84, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(jnote, 16, 12, "Catatan untuk Ustadz:", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_MUTED });
  b.txt(jnote, 16, 40, "Huruf tsa sudah dibaca jelas.", { fontStyle: "Regular", fontSize: 13, fill: TEXT_DARK });

  b.pill(s2Body, 20, 434, 320, 56, EMERALD_DEEP, "Simpan untuk Diperiksa Ustadz ✓", "#FFFFFF", 13.5, "Bold", { cornerRadius: 16 }, "s2_save");
  b.txt(s2Body, 20, 502, "Aman: laporan baru terkirim ke orang tua setelah disetujui Ustadz.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED, textAlign: "center" }, 320);

  // S3
  b.txt(undefined, COL_X[2], SCREEN_Y - 26, "S3 • Kirim ke HP Ustadz", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const s3 = b.frame(undefined, COL_X[2], SCREEN_Y, 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "S3_Kirim_Ke_Ustadz", "s3");
  b.headerPrimary(s3, allIds, "Kirim ke Ustadz", "3 Catatan Siap Diperiksa", 148, "s3_back");
  const s3Body = b.frame(s3, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  for (const [nm, mat, st, bg, fg, iy] of [
    ["Bima Aditya", "Iqro 3 Hal. 8 • Lancar", "Siap Kirim", SOFT_BLUE, INFO_BLUE, 14],
    ["Aisyah Putri", "Doa Masjid • Lancar", "Siap Kirim", SOFT_BLUE, INFO_BLUE, 102],
    ["Zahra (Baru)", "Iqro 1 Hal. 2 • Dibantu", "Data Baru", SOFT_GOLD, AMBER_TEXT, 190],
  ]) {
    const r = b.frame(s3Body, 20, iy, 320, 78, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
    b.txt(r, 16, 14, nm, { fontStyle: "Bold", fontSize: 14, fill: TEXT_DARK });
    b.txt(r, 16, 42, mat, { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED });
    b.pill(r, 204, 24, 102, 30, bg, st, fg, 12, "Bold", { cornerRadius: 8, name: "BadgeDraftState" });
  }

  b.pill(s3Body, 20, 290, 320, 56, EMERALD_DEEP, "Kirim Antar-HP Tanpa Kuota", "#FFFFFF", 13, "Bold", { cornerRadius: 16 }, "s3_send_qs");
  b.pill(s3Body, 20, 358, 320, 56, GREEN_CTA, "Kirim lewat WhatsApp ke Ustadz", "#FFFFFF", 13, "Bold", { cornerRadius: 16, effects: SHADOW_PILL }, "s3_send_wa");
  b.frame(s3Body, 20, 430, 320, 86, { fill: SOFT_EMERALD, cornerRadius: 14 });
  b.txt(s3Body, 32, 444, "Setelah dikirim, minta Ustadz membuka menu 'Periksa Catatan Pembantu' di HP Ustadz.", { fontStyle: "SemiBold", fontSize: 12.5, fill: GREEN_TEXT }, 296);

  b.flowArrow(COL_X[0] + 368, SCREEN_Y + 360, COL_X[1] - 8, "Ketuk Simak");
  b.flowArrow(COL_X[1] + 368, SCREEN_Y + 360, COL_X[2] - 8, "Siap Dikirim");

  b.flushTokenBinds(allIds);
  return b;
}

// =========================================================================
// PAGE 5: CROSS-ROLE JOURNEY MAP (INTERACTIVE NAVIGATION + 48dp TARGETS)
// =========================================================================
function buildCrossRoleMap(allIds) {
  const b = new Builder();
  b.add("page.add", { name: "05 • Peta Alur Semua Peran (Ramah Awam)" });
  b.add("page.setBackground", { color: BG_CANVAS });

  const p5Root = b.frame(undefined, 0, 0, 1780, 1140, { fill: BG_CANVAS }, "P5_Peta_Alur_Interaktif", "p5_root");
  b.txt(p5Root, 80, 36, "Peta Hubungan 4 Pengguna TPQ Digital — Tema Zamrud & Terintegrasi (29 Layar)", { fontStyle: "Bold", fontSize: 24, fill: TEXT_DARK });
  b.txt(p5Root, 80, 72, "Ketuk kotak layar di bawah untuk membuka layar peran utama, atau pilih tombol layar tambahan D1–D12 di bagian bawah peta.", { fontStyle: "Regular", fontSize: 13, fill: TEXT_MUTED });

  function lane(y, title, col, items) {
    const ln = b.frame(p5Root, 80, y, 1620, 198, { fill: BG_CARD, cornerRadius: 20, effects: SHADOW_CARD });
    b.rect(ln, 0, 0, 18, 198, { fill: col, cornerRadius: [20, 0, 0, 20] });
    b.txt(ln, 36, 16, title, { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK });

    items.forEach((it, idx) => {
      const nx = 36 + idx * 314;
      const ny = 52;
      const bg = it.kind === "start" ? col : it.kind === "done" ? SOFT_EMERALD : it.kind === "warn" ? SOFT_GOLD : BG_SCREEN;
      const fg = it.kind === "start" ? "#FFFFFF" : it.kind === "done" ? GREEN_TEXT : it.kind === "warn" ? AMBER_TEXT : TEXT_DARK;
      const st = it.kind === "done" ? GREEN_CTA : it.kind === "warn" ? GOLD_FAB : BORDER_CARD;
      const pillBg = it.kind === "start" ? BG_CARD : SOFT_BLUE;
      const pillFg = it.kind === "start" ? col : INFO_BLUE;

      const box = b.frame(ln, nx, ny, 250, 124, { fill: bg, cornerRadius: 14, stroke: st, strokeWeight: 1.5 }, `MapCard_${it.tag}`, it.tag);
      b.pill(box, 14, 12, 118, 26, pillBg, it.code, pillFg, 12, "Bold", { cornerRadius: 8, name: "BadgeScreenCode" });
      b.txt(box, 14, 46, it.title, { fontStyle: "Bold", fontSize: 13.5, fill: fg }, 222);
      b.txt(box, 14, 72, it.desc, { fontStyle: "Regular", fontSize: 12, fill: it.kind === "start" ? "#FFFFFF" : TEXT_MUTED }, 222);

      if (idx < items.length - 1) {
        b.add("node.create", {
          type: "arrow",
          parent: ln,
          x: nx + 254,
          y: ny + 62,
          width: 56,
          height: 0,
          props: { stroke: col, strokeWeight: 2.2, endCap: "triangleArrow" },
        });
      }
    });
  }

  lane(124, "1. KEPALA / ADMIN / BENDAHARA TPQ (A1–A5 + D1–D6)", EMERALD_DEEP, [
    { code: "D1 → A1", kind: "start", title: "Beranda Kepala", desc: "Ringkasan hadir, setor & kas harian", tag: "map_a1" },
    { code: "A2 ↔ D2", kind: "normal", title: "Data Anak & Guru", desc: "Tambah anak (628...), Excel & kosong", tag: "map_a2" },
    { code: "A3 ↔ D3", kind: "normal", title: "Infaq & Transfer", desc: "Uji QRIS Rp1.000 & cek pesan bank", tag: "map_a3" },
    { code: "A4 ↔ D4", kind: "warn", title: "Buku Kas & PIN", desc: "Catat kas & kunci PIN 6 angka", tag: "map_a4" },
    { code: "A5 ↔ D6", kind: "done", title: "Jadwal & Backup", desc: "Pengganti, WA & 12 kata pemulihan", tag: "map_a5" },
  ]);

  lane(344, "2. USTADZ / USTADZAH PENYIMAK (U1–U5 + D7–D8, D12)", GREEN_CTA, [
    { code: "D1 → U1", kind: "start", title: "Antrean Mengaji", desc: "Cari nama, belum setor & ulang", tag: "map_u1" },
    { code: "U2", kind: "normal", title: "Absen 1 Kelas", desc: "Semua hadir, ketuk yang berhalangan", tag: "map_u2" },
    { code: "U3 ↔ D7", kind: "done", title: "Catat Mengaji", desc: "Pilih 114 surat/doa + kirim WA 1 ketuk", tag: "map_u3" },
    { code: "S3 → U4", kind: "normal", title: "Periksa Pembantu", desc: "Terima kiriman & setujui 1 ketuk", tag: "map_u4" },
    { code: "U5 ↔ D8", kind: "warn", title: "Ulang & Koreksi", desc: "Ubah/batal, rapor diperbaiki otomatis", tag: "map_u5" },
  ]);

  lane(564, "3. WALI SANTRI / ORANG TUA (W1 → D9 → W2–W4 + D10)", AMBER_TEXT, [
    { code: "U3 → W1", kind: "start", title: "Pesan WhatsApp", desc: "Kartu gambar mengaji + link rapor", tag: "map_w1" },
    { code: "D9", kind: "warn", title: "Pintu 4 Angka HP", desc: "Ketik 4 angka akhir WA untuk privasi", tag: "map_d9" },
    { code: "W2 → W3", kind: "normal", title: "Rapor & Piagam", desc: "Peta surat warna+simbol & piagam PDF", tag: "map_w2" },
    { code: "W4", kind: "done", title: "Bayar Infaq QRIS", desc: "Bayar QRIS kode unik & kirim bukti WA", tag: "map_w4" },
  ]);

  lane(784, "4. SANTRI SENIOR / KAKAK PEMBANTU (S1–S3 → U4)", INFO_BLUE, [
    { code: "D1 → S1", kind: "start", title: "Daftar Adik", desc: "Ambil daftar terbaru dari HP Ustadz", tag: "map_s1" },
    { code: "S2", kind: "warn", title: "Simak Iqro & Doa", desc: "Tanpa akses kas/WA langsung ke wali", tag: "map_s2" },
    { code: "S3 → U4", kind: "done", title: "Kirim ke Ustadz", desc: "Antar-HP tanpa kuota atau WA ke U4", tag: "map_s3" },
  ]);

  const dBar = b.frame(p5Root, 80, 1004, 1620, 96, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(dBar, 24, 10, "Buka Langsung Layar Tambahan (D1–D12):", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  const dBtns = [
    ["D1 Setup", "map_btn_d1"], ["D2 Anak", "map_btn_d2"], ["D3 QRIS", "map_btn_d3"],
    ["D4 Kas/PIN", "map_btn_d4"], ["D5 Ganti/WA", "map_btn_d5"], ["D6 Pulihkan", "map_btn_d6"],
    ["D7 Surat", "map_btn_d7"], ["D8 Koreksi", "map_btn_d8"], ["D10 Piagam", "map_btn_d10"],
    ["D11 Kosong", "map_btn_d11"], ["D12 Bantuan", "map_btn_d12"], ["W3 Peta", "map_btn_w3"],
  ];
  dBtns.forEach(([lbl, tag], i) => {
    b.pill(dBar, 24 + i * 132, 38, 122, 48, SOFT_EMERALD, lbl, GREEN_TEXT, 12.5, "Bold", { cornerRadius: 10 }, tag);
  });

  b.flushTokenBinds(allIds);
  return b;
}

// =========================================================================
// PAGE 6: ONBOARDING & DETAIL KEPALA (D1–D6)
// =========================================================================
function buildPage6(allIds) {
  const b = new Builder();
  b.add("page.add", { name: "06 • Onboarding & Form Detail Kepala" });
  b.add("page.setBackground", { color: BG_CANVAS });

  b.txt(undefined, 100, 28, "Layar Tambahan (1/2): Mulai Awal & Form Detail Kepala / Bendahara", { fontStyle: "Bold", fontSize: 23, fill: TEXT_DARK });
  b.txt(undefined, 100, 62, "Dilengkapi ikon peran bermakna, dialog konfirmasi sebelum menonaktifkan data/menimpa cadangan, & tombol >=48dp.", { fontStyle: "Regular", fontSize: 13, fill: TEXT_MUTED });
  b.pill(undefined, 100, 96, 640, 30, SOFT_EMERALD, "D1 SETUP → D2 ANAK → D3 QRIS → D4 KAS & PIN → D5 PENGGANTI & WA → D6 PULIHKAN", GREEN_TEXT, 12, "Bold", { cornerRadius: 8, sizingH: "hug", padding: [0, 14, 0, 14], name: "BannerFlowHeader" });

  // D1 (with vector role icons!)
  b.txt(undefined, COL_X3[0], ROW_Y[0] - 26, "D1 • Pilih Peran & Setup Awal", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d1 = b.frame(undefined, COL_X3[0], ROW_Y[0], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D1_Pilih_Peran_Setup", "d1");
  b.headerPrimary(d1, allIds, "Selamat Datang", "Pilih peran untuk memulai TPQ Digital", 148);
  const d1Body = b.frame(d1, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  for (const [ttl, sub, bg, act, py, tag, ik] of [
    ["Kepala / Bendahara TPQ", "Atur santri, infaq & cadangan", SOFT_EMERALD, true, 12, "d1_admin", "shield_check"],
    ["Ustadz / Ustadzah Penyimak", "Catat ngaji & kabari wali", BG_CARD, false, 90, "d1_ustadz", "book"],
    ["Santri Senior (Pembantu)", "Bantu simak adik Iqro & Doa", BG_CARD, false, 168, "d1_mentor", "users"],
  ]) {
    const r = b.frame(d1Body, 20, py, 320, 70, { fill: bg, cornerRadius: 16, effects: SHADOW_CARD, stroke: act ? EMERALD_DEEP : "#FFFFFF", strokeWeight: act ? 2 : 0 }, `Role_${ttl}`, tag);
    b.iconBadge(r, 14, 16, 38, act ? EMERALD_DEEP : SOFT_EMERALD, ik, act ? "#FFFFFF" : GREEN_TEXT);
    b.txt(r, 62, 11, ttl, { fontStyle: "Bold", fontSize: 13.5, fill: TEXT_DARK });
    b.txt(r, 62, 36, sub, { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED }, 244);
  }

  const fSetup = b.frame(d1Body, 20, 246, 320, 224, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(fSetup, 16, 10, "Isi Singkat Data TPQ (2 Menit):", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.frame(fSetup, 16, 36, 288, 38, { fill: SOFT_INPUT, cornerRadius: 10 });
  b.txt(fSetup, 26, 45, "TPQ Al-Ikhlas • Kepala: Ust. H. Ahmad", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  b.frame(fSetup, 16, 80, 288, 38, { fill: SOFT_INPUT, cornerRadius: 10 });
  b.txt(fSetup, 26, 89, "Tarif Infaq: Rp 100.000/bln • Metode Iqro", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  b.pill(fSetup, 16, 126, 138, 48, SOFT_BLUE, "Ambil File Excel", INFO_BLUE, 12.5, "Bold", { cornerRadius: 12 }, "d1_csv");
  b.pill(fSetup, 166, 126, 138, 48, SOFT_EMERALD, "Ambil Kontak", GREEN_TEXT, 12.5, "Bold", { cornerRadius: 12 }, "d1_kontak");
  b.txt(fSetup, 16, 184, "Tanda Tangan Piagam PDF: Tersimpan ✓", { fontStyle: "Medium", fontSize: 12, fill: GREEN_TEXT }, 288);

  b.pill(d1Body, 20, 478, 320, 48, SOFT_GRAY, "Coba Dulu? Muat Data Contoh", TEXT_DARK, 12.5, "Bold", { cornerRadius: 12 }, "d1_demo");
  b.pill(d1Body, 20, 534, 320, 54, GREEN_CTA, "Mulai Gunakan Aplikasi →", "#FFFFFF", 13.5, "Bold", { cornerRadius: 16, effects: SHADOW_PILL }, "d1_start");

  // D2 (`d2_nonaktif` now opens confirmation dialog `ov_confirm_lulus`!)
  b.txt(undefined, COL_X3[1], ROW_Y[0] - 26, "D2 • Form Tambah / Edit Anak", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d2 = b.frame(undefined, COL_X3[1], ROW_Y[0], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D2_Form_Data_Anak", "d2");
  b.headerPrimary(d2, allIds, "Data Anak Baru", "Isi data anak & nomor WA orang tua", 148, "d2_back");
  const d2Body = b.frame(d2, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  const df = b.frame(d2Body, 20, 12, 320, 214, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.frame(df, 16, 12, 288, 42, { fill: SOFT_INPUT, cornerRadius: 10 });
  b.txt(df, 26, 23, "Nama: Raka Pratama", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  b.frame(df, 16, 60, 288, 42, { fill: SOFT_INPUT, cornerRadius: 10 });
  b.txt(df, 26, 71, "Wali: Bapak Hendra", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  b.frame(df, 16, 108, 288, 44, { fill: SOFT_INPUT, cornerRadius: 10 });
  b.txt(df, 26, 119, "No WA: 0812-3456-7890", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_DARK });
  b.pill(df, 16, 162, 288, 38, SOFT_EMERALD, "Diubah ke 6281234567890 ✓", GREEN_TEXT, 12, "Bold", { cornerRadius: 8, name: "BadgeFormatWA" });

  const infF = b.frame(d2Body, 20, 236, 320, 198, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(infF, 16, 12, "Kategori Infaq Bulanan:", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_MUTED });
  b.instance(infF, allIds.comp_kategori_infaq, 16, 38);
  b.txt(infF, 16, 100, "Masuk Tengah Bulan:", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_MUTED });
  b.instance(infF, allIds.comp_bulan_infaq, 16, 128);

  b.pill(d2Body, 20, 446, 320, 52, GREEN_CTA, "Simpan Data Anak ✓", "#FFFFFF", 13.5, "Bold", { cornerRadius: 16, effects: SHADOW_PILL }, "d2_save");
  b.pill(d2Body, 20, 508, 320, 48, SOFT_CORAL, "Anak Lulus? Pindahkan ke Alumni", CORAL_TEXT, 12.5, "Bold", { cornerRadius: 14 }, "d2_nonaktif");

  // D3
  b.txt(undefined, COL_X3[2], ROW_Y[0] - 26, "D3 • Uji QRIS & Hasil Cek Bank", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d3 = b.frame(undefined, COL_X3[2], ROW_Y[0], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D3_Uji_QRIS_Bank", "d3");
  b.headerPrimary(d3, allIds, "Pengaturan QRIS", "Pastikan QRIS TPQ cocok semua bank", 148, "d3_back");
  const d3Body = b.frame(d3, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  const qMod = b.frame(d3Body, 20, 12, 320, 240, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(qMod, 16, 12, "Pilih Cara Kerja QRIS:", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.pill(qMod, 16, 38, 140, 48, EMERALD_DEEP, "QRIS Asli ✓", "#FFFFFF", 12.5, "Bold", { cornerRadius: 10 }, "d3_qris_ok");
  b.pill(qMod, 164, 38, 140, 48, SOFT_GRAY, "Otomatis", TEXT_DARK, 12.5, "Bold", { cornerRadius: 10 }, "d3_qris_err");
  b.frame(qMod, 16, 98, 288, 66, { fill: SOFT_EMERALD, cornerRadius: 12 });
  b.txt(qMod, 26, 108, "Uji Mandiri Rp 1.000: Lulus ✓", { fontStyle: "Bold", fontSize: 12.5, fill: GREEN_TEXT });
  b.txt(qMod, 26, 134, "Cocok BCA, BRI, GoPay & DANA", { fontStyle: "Medium", fontSize: 12.5, fill: TEXT_DARK });
  b.pill(qMod, 16, 176, 288, 48, SOFT_BLUE, "Pindai Ulang Gambar QRIS TPQ", INFO_BLUE, 12.5, "Bold", { cornerRadius: 10 }, "d3_scan_qris");

  const bRes = b.frame(d3Body, 20, 264, 320, 294, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD });
  b.txt(bRes, 16, 12, "Hasil Tempel Pesan Bank / WA:", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.frame(bRes, 16, 40, 288, 72, { fill: SOFT_INPUT, cornerRadius: 10, stroke: BORDER_CARD, strokeWeight: 1 });
  b.txt(bRes, 24, 48, "\"Uang QRIS Rp 198.602 diterima (potongan admin 0.7%)\"", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_DARK }, 272);
  b.frame(bRes, 16, 122, 288, 92, { fill: SOFT_GOLD, cornerRadius: 12, stroke: GOLD_FAB, strokeWeight: 1 });
  b.txt(bRes, 26, 130, "Cocok Tagihan Keluarga:", { fontStyle: "Bold", fontSize: 12.5, fill: AMBER_TEXT });
  b.txt(bRes, 26, 154, "Nisa & Bima • Rp 200.002", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.txt(bRes, 26, 180, "2 anak ditandai lunas sekaligus", { fontStyle: "Medium", fontSize: 12.5, fill: AMBER_TEXT });
  b.pill(bRes, 16, 228, 288, 48, GREEN_CTA, "Benar, Tandai Sudah Bayar ✓", "#FFFFFF", 12.5, "Bold", { cornerRadius: 12, effects: SHADOW_PILL }, "d3_next");

  // D4
  b.txt(undefined, COL_X3[0], ROW_Y[1] - 26, "D4 • Catat Kas & Kunci PIN Keuangan", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d4 = b.frame(undefined, COL_X3[0], ROW_Y[1], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D4_Kas_PIN", "d4");
  b.headerWhite(d4, allIds, "Catat Uang & Kunci PIN", "d4_back");

  const kForm = b.frame(d4, 20, 72, 320, 286, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(kForm, 16, 12, "Form Catat Uang Kas:", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.instance(kForm, allIds.comp_kas_jenis, 16, 40);
  b.frame(kForm, 16, 98, 288, 40, { fill: SOFT_INPUT, cornerRadius: 10 });
  b.txt(kForm, 26, 108, "Jumlah: Rp 85.000", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_DARK });
  b.frame(kForm, 16, 146, 288, 40, { fill: SOFT_INPUT, cornerRadius: 10 });
  b.txt(kForm, 26, 156, "Ket: Beli 10 Buku Iqro", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_DARK });
  b.pill(kForm, 16, 198, 288, 48, EMERALD_DEEP, "Simpan ke Buku Kas ✓", "#FFFFFF", 13, "Bold", { cornerRadius: 12 }, "d4_save_kas");
  b.txt(kForm, 16, 254, "Saldo kas otomatis diperbarui.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED, textAlign: "center" }, 288);

  const pinBox = b.frame(d4, 20, 368, 320, 360, { fill: EMERALD_DEEP, cornerRadius: 22, effects: SHADOW_CARD }, "PINKeypadBox", "d4_pin_verify");
  b.txt(pinBox, 20, 14, "Kunci Halaman Uang (PIN)", { fontStyle: "Bold", fontSize: 14, fill: "#FFFFFF", textAlign: "center" }, 280);
  b.txt(pinBox, 20, 40, "Ketuk 6 angka atau Sidik Jari", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_ON_HEADER_SUB, textAlign: "center" }, 280);
  const dotsR = b.frame(pinBox, 64, 70, 192, 24, { fill: null, layout: "horizontal", gap: 12, mainAlign: "center", crossAlign: "center" });
  for (let i = 0; i < 6; i++) b.ellipse(dotsR, 0, 0, 16, 16, { fill: i < 4 ? GOLD_FAB : EMERALD_PILL_ON_DARK });

  [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["Sidik", "0", "Hapus"]].forEach((row, rIdx) => {
    row.forEach((k, cIdx) => {
      b.pill(pinBox, 38 + cIdx * 84, 108 + rIdx * 58, 76, 48, EMERALD_PILL_ON_DARK, k, "#FFFFFF", k.length > 1 ? 12.5 : 16, "Bold", { cornerRadius: 12, name: `Keypad_${k}` });
    });
  });

  // D5
  b.txt(undefined, COL_X3[1], ROW_Y[1] - 26, "D5 • Pilih Pengganti & Pesan WA", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d5 = b.frame(undefined, COL_X3[1], ROW_Y[1], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D5_Pengganti_WA", "d5");
  b.headerWhite(d5, allIds, "Pilih Pengganti & WA", "d5_back");

  const pgCard = b.frame(d5, 20, 72, 320, 252, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(pgCard, 16, 10, "Master Jadwal (Sen–Sab • 16:00 • Teras):", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_DARK });
  for (const [nm, sp, act, py] of [
    ["Ustadz Fajar", "Mengajar Iqro & Doa ✓", true, 40],
    ["Ustadz Ali", "Mengajar Tahfidz", false, 108],
  ]) {
    const gr = b.frame(pgCard, 16, py, 288, 60, { fill: act ? SOFT_EMERALD : SOFT_INPUT, cornerRadius: 12, stroke: act ? EMERALD_DEEP : BORDER_CARD, strokeWeight: 1.5 });
    b.txt(gr, 14, 10, nm, { fontStyle: "Bold", fontSize: 13.5, fill: TEXT_DARK });
    b.txt(gr, 14, 34, sp, { fontStyle: "SemiBold", fontSize: 12.5, fill: act ? GREEN_TEXT : TEXT_MUTED });
  }
  b.pill(pgCard, 16, 184, 288, 48, GREEN_CTA, "Tetapkan & Kabari via WA ✓", "#FFFFFF", 12.5, "Bold", { cornerRadius: 12 }, "d5_tetapkan");

  const waEd = b.frame(d5, 20, 336, 320, 384, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(waEd, 16, 14, "Ubah Kata Sambutan Pesan WA:", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.frame(waEd, 16, 44, 288, 128, { fill: SOFT_INPUT, cornerRadius: 12, stroke: BORDER_CARD, strokeWeight: 1 });
  b.txt(waEd, 26, 54, "Assalamu'alaikum Bapak/Ibu,\nAnanda {Nama Anak} mengaji {Bacaan}, hasil {Nilai}.\nCatatan: {Pesan} • {Nominal}", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_DARK }, 268);
  b.txt(waEd, 16, 184, "Ketuk sisip kata otomatis:", { fontStyle: "SemiBold", fontSize: 12.5, fill: TEXT_MUTED });
  b.pill(waEd, 16, 212, 92, 48, SOFT_BLUE, "+ Nama", INFO_BLUE, 12.5, "Bold", { cornerRadius: 10 }, "d5_tag_1");
  b.pill(waEd, 114, 212, 92, 48, SOFT_BLUE, "+ Bacaan", INFO_BLUE, 12.5, "Bold", { cornerRadius: 10 }, "d5_tag_2");
  b.pill(waEd, 212, 212, 92, 48, SOFT_BLUE, "+ Rp / Nilai", INFO_BLUE, 12, "Bold", { cornerRadius: 10 }, "d5_tag_3");
  b.pill(waEd, 16, 276, 288, 48, EMERALD_DEEP, "Simpan Contoh Pesan ✓", "#FFFFFF", 13, "Bold", { cornerRadius: 12 }, "d5_next");

  // D6 (`d6_restore` now opens confirmation dialog `ov_confirm_restore`!)
  b.txt(undefined, COL_X3[2], ROW_Y[1] - 26, "D6 • 12 Kata Kunci & Pulihkan Data", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d6 = b.frame(undefined, COL_X3[2], ROW_Y[1], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D6_Pemulihan_Restore", "d6");
  b.headerPrimary(d6, allIds, "Kunci & Pulihkan", "Jaga data saat ganti/rusak HP", 148, "d6_back");
  const d6Body = b.frame(d6, 0, 122, 360, 638, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  const rk = b.frame(d6Body, 20, 12, 320, 246, { fill: SOFT_GOLD, cornerRadius: 18, stroke: GOLD_FAB, strokeWeight: 1.5 });
  b.txt(rk, 16, 12, "Catat 12 Kata Kunci Ini:", { fontStyle: "Bold", fontSize: 13, fill: AMBER_TEXT });
  b.txt(rk, 16, 36, "Tulis di buku TPQ untuk membuka file bila lupa sandi.", { fontStyle: "Medium", fontSize: 12.5, fill: TEXT_DARK }, 288);
  const words = ["1. ALAM", "2. BINTANG", "3. CAHAYA", "4. DOA", "5. FAJAR", "6. HARAP", "7. IKHLAS", "8. JALAN", "9. KASIH", "10. LANGIT", "11. NUR", "12. ZAMAN"];
  const wg = b.frame(rk, 16, 82, 288, 150, { fill: BG_CARD, cornerRadius: 12 });
  words.forEach((w, i) => {
    b.txt(wg, 10 + (i % 3) * 94, 12 + Math.floor(i / 3) * 34, w, { fontStyle: "Bold", fontSize: 12, fill: TEXT_DARK });
  });

  const rst = b.frame(d6Body, 20, 270, 320, 316, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(rst, 16, 14, "Pulihkan Data dari Cadangan:", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK });
  b.pill(rst, 16, 44, 288, 48, SOFT_BLUE, "Pilih File Cadangan di HP", INFO_BLUE, 12.5, "Bold", { cornerRadius: 12 }, "d6_pick_hp");
  b.pill(rst, 16, 102, 288, 48, SOFT_EMERALD, "Ambil dari Google Drive TPQ", GREEN_TEXT, 12.5, "Bold", { cornerRadius: 12 }, "d6_pick_drive");
  const sandiInp = b.frame(rst, 16, 160, 288, 56, { fill: SOFT_INPUT, cornerRadius: 10 });
  b.txt(sandiInp, 12, 6, "Sandi 6 Angka Cadangan:", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_DARK });
  b.txt(sandiInp, 12, 28, "Ketik 6 angka sandi...", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED });
  b.pill(rst, 16, 228, 288, 52, GREEN_CTA, "Pulihkan Semua Data Sekarang", "#FFFFFF", 12.5, "Bold", { cornerRadius: 14, effects: SHADOW_PILL }, "d6_restore");

  b.flowArrow(COL_X3[0] + 368, ROW_Y[0] + 360, COL_X3[1] - 8, "Tambah Anak");
  b.flowArrow(COL_X3[1] + 368, ROW_Y[0] + 360, COL_X3[2] - 8, "Atur QRIS");
  b.flowArrow(COL_X3[0] + 368, ROW_Y[1] + 360, COL_X3[1] - 8, "Pengganti & WA");
  b.flowArrow(COL_X3[1] + 368, ROW_Y[1] + 360, COL_X3[2] - 8, "Pulihkan Data");

  b.flushTokenBinds(allIds);
  return b;
}

// =========================================================================
// PAGE 7: SUB-LAYAR USTADZ, WALI & KONDISI (D7–D12)
// =========================================================================
function buildPage7(allIds) {
  const b = new Builder();
  b.add("page.add", { name: "07 • Sub-Layar Ustadz, Wali & Kondisi" });
  b.add("page.setBackground", { color: BG_CANVAS });

  b.txt(undefined, 100, 28, "Layar Tambahan (2/2): Pemilih Surat, Koreksi, Pintu Wali, Piagam, Kosong & Error", { fontStyle: "Bold", fontSize: 23, fill: TEXT_DARK });
  b.txt(undefined, 100, 62, "Dilengkapi stempel bintang Rub el Hizb (D10), ilustrasi vektor D11/D12, huruf Arab & tombol >=48dp aman batas Android.", { fontStyle: "Regular", fontSize: 13, fill: TEXT_MUTED });
  b.pill(undefined, 100, 96, 620, 30, SOFT_EMERALD, "D7 BACAAN → D8 KOREKSI → D9 PINTU WALI → D10 PIAGAM → D11 KOSONG → D12 BANTUAN", GREEN_TEXT, 12, "Bold", { cornerRadius: 8, sizingH: "hug", padding: [0, 14, 0, 14], name: "BannerFlowHeader" });

  // D7 (with Search Icon + Arabic Surat clue!)
  b.txt(undefined, COL_X3[0], ROW_Y[0] - 26, "D7 • Pilih Surat, Jilid & Tadarus", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d7 = b.frame(undefined, COL_X3[0], ROW_Y[0], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D7_Pilih_Bacaan", "d7");
  b.headerWhite(d7, allIds, "Pilih Bacaan Anak", "d7_back");

  b.instance(d7, allIds.comp_kategori_bacaan, 20, 72);

  const sb = b.frame(d7, 20, 134, 320, 56, { fill: BG_CARD, cornerRadius: 12, effects: SHADOW_CARD });
  b.icon(sb, 12, 20, "search", INFO_BLUE);
  b.txt(sb, 40, 6, "Cari Nama Surat, Juz, atau Doa:", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_DARK });
  b.txt(sb, 40, 28, "Contoh: An-Naba atau Juz 2...", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED });

  for (const [ttl, sub, bd, bg, fg, iy, rTag, arTitle] of [
    ["78. Surah An-Naba'", "Juz 30 • 40 Ayat", "Ayat 11", SOFT_EMERALD, GREEN_TEXT, 200, "d7_row_1", "النَّبَأ"],
    ["79. Surah An-Nazi'at", "Juz 30 • 46 Ayat", "Ulang", SOFT_GOLD, AMBER_TEXT, 286, "d7_row_2", "النَّازِعَات"],
    ["Tadarus Juz 2", "Mushaf Tanpa Hafalan", "Hal. 25", SOFT_BLUE, INFO_BLUE, 372, "d7_row_3", null],
    ["Doa Tidur & Hadits", "Doa Harian, Hadits & Ibadah", "Lulus ✓", SOFT_EMERALD, GREEN_TEXT, 458, "d7_row_4", null],
  ]) {
    const r = b.frame(d7, 20, iy, 320, 78, { fill: BG_CARD, cornerRadius: 16, effects: SHADOW_CARD }, `PickRow_${rTag}`, rTag);
    b.txt(r, 14, 13, ttl, { fontStyle: "Bold", fontSize: 13.5, fill: TEXT_DARK });
    b.txt(r, 14, 41, sub, { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED });
    if (arTitle) b.arabic(r, 140, 34, arTitle, { fontStyle: "Bold", fontSize: 15, fill: EMERALD_DEEP }, 70);
    b.pill(r, 218, 22, 90, 34, bg, bd, fg, 12.5, "Bold", { cornerRadius: 10, name: "BadgeSuratState" });
  }
  b.pill(d7, 20, 550, 320, 52, GREEN_CTA, "Pilih Bacaan Ini ✓", "#FFFFFF", 13.5, "Bold", { cornerRadius: 16 }, "d7_next");

  // D8
  b.txt(undefined, COL_X3[1], ROW_Y[0] - 26, "D8 • Ubah, Tolak & Konfirmasi Batal", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d8 = b.frame(undefined, COL_X3[1], ROW_Y[0], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D8_Modal_Koreksi", "d8");
  b.headerWhite(d8, allIds, "Ubah / Tolak Catatan", "d8_back");

  const edM = b.frame(d8, 20, 74, 320, 294, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD });
  b.txt(edM, 16, 12, "Ubah Catatan Raka Pratama:", { fontStyle: "Bold", fontSize: 14, fill: TEXT_DARK });
  b.frame(edM, 16, 42, 288, 40, { fill: SOFT_INPUT, cornerRadius: 10 });
  b.txt(edM, 26, 52, "An-Naba' • Ayat 11 sampai 18", { fontStyle: "Bold", fontSize: 12.5, fill: INFO_BLUE });
  b.instance(edM, allIds.comp_nilai_edit, 16, 92);
  b.frame(edM, 16, 150, 288, 56, { fill: SOFT_EMERALD, cornerRadius: 10 });
  b.txt(edM, 26, 158, "Tenang: peta surat & nilai raport ikut diperbarui otomatis.", { fontStyle: "SemiBold", fontSize: 12.5, fill: GREEN_TEXT }, 268);
  b.pill(edM, 16, 222, 288, 48, EMERALD_DEEP, "Simpan Perubahan ✓", "#FFFFFF", 13, "Bold", { cornerRadius: 12 }, "d8_save_edit");

  const delM = b.frame(d8, 20, 382, 320, 258, { fill: BG_CARD, cornerRadius: 20, effects: SHADOW_CARD, stroke: CORAL, strokeWeight: 1.5 });
  b.txt(delM, 20, 14, "Yakin Batalkan Catatan?", { fontStyle: "Bold", fontSize: 15, fill: CORAL_TEXT, textAlign: "center" }, 280);
  b.txt(delM, 20, 46, "Catatan An-Naba' 11–20 hari ini dihapus dan progres kembali seperti semula.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_DARK, textAlign: "center" }, 280);
  b.pill(delM, 20, 130, 280, 48, SOFT_GRAY, "Tidak Jadi (Tutup)", TEXT_DARK, 13, "Bold", { cornerRadius: 12 }, "d8_cancel_del");
  b.pill(delM, 20, 188, 280, 48, CORAL, "Ya, Batalkan Catatan Ini", "#FFFFFF", 13, "Bold", { cornerRadius: 12 }, "d8_confirm_del");

  // D9
  b.txt(undefined, COL_X3[2], ROW_Y[0] - 26, "D9 • Pintu Rapor Wali (4 Angka HP)", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d9 = b.frame(undefined, COL_X3[2], ROW_Y[0], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D9_Pintu_Wali", "d9");
  b.headerPrimary(d9, allIds, "Rapor TPQ Al-Ikhlas", "Halaman khusus Orang Tua Raka Pratama", 162, "d9_back");
  const d9Body = b.frame(d9, 0, 134, 360, 626, { fill: BG_SCREEN, cornerRadius: [28, 28, 0, 0] });

  const gate = b.frame(d9Body, 20, 20, 320, 344, { fill: BG_CARD, cornerRadius: 20, effects: SHADOW_CARD });
  b.txt(gate, 20, 18, "Assalamu'alaikum,\nBapak/Ibu Hendra", { fontStyle: "Bold", fontSize: 17, fill: TEXT_DARK, textAlign: "center" }, 280);
  b.txt(gate, 20, 78, "Ketik 4 angka terakhir nomor WA Anda:", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED, textAlign: "center" }, 280);
  const pRow = b.frame(gate, 44, 134, 232, 60, { fill: null, layout: "horizontal", gap: 10 });
  for (const ch of ["7", "8", "9", "0"]) {
    const bx = b.frame(pRow, 0, 0, 50, 58, { fill: SOFT_INPUT, cornerRadius: 14, stroke: EMERALD_DEEP, strokeWeight: 1.8, layout: "horizontal", mainAlign: "center", crossAlign: "center" });
    b.txt(bx, 0, 0, ch, { fontStyle: "Bold", fontSize: 22, fill: EMERALD_DEEP });
  }
  b.txt(gate, 20, 212, "Contoh: 0812-3456-7890 → 7890", { fontStyle: "SemiBold", fontSize: 12.5, fill: GREEN_TEXT, textAlign: "center" }, 280);
  b.pill(gate, 20, 260, 280, 54, GREEN_CTA, "Buka Rapor Anak Sekarang ✓", "#FFFFFF", 13.5, "Bold", { cornerRadius: 14, effects: SHADOW_PILL }, "d9_open");

  b.frame(d9Body, 20, 382, 320, 82, { fill: SOFT_BLUE, cornerRadius: 14 });
  b.txt(d9Body, 30, 396, "Tidak perlu download aplikasi dan tidak perlu membuat password baru.", { fontStyle: "SemiBold", fontSize: 12.5, fill: INFO_BLUE, textAlign: "center" }, 300);

  // D10 (with authentic 8-point Rub el Hizb geometric rosette seal!)
  b.txt(undefined, COL_X3[0], ROW_Y[1] - 26, "D10 • Pratinjau Piagam Khatam PDF", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d10 = b.frame(undefined, COL_X3[0], ROW_Y[1], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D10_Piagam_PDF", "d10");
  b.headerWhite(d10, allIds, "Piagam Penghargaan", "d10_back");

  const cert = b.frame(d10, 20, 76, 320, 464, { fill: BG_CARD, cornerRadius: 20, effects: SHADOW_CARD, stroke: GOLD_FAB, strokeWeight: 2.5 });
  b.rect(cert, 12, 12, 296, 440, { fill: "none", stroke: GOLD_FAB, strokeWeight: 1.2, cornerRadius: 14 });
  b.iconBadge(cert, 130, 28, 60, SOFT_GOLD, "rosette", AMBER_TEXT);
  b.txt(cert, 20, 102, "PIAGAM KHATAM JUZ 'AMMA", { fontStyle: "Bold", fontSize: 15.5, fill: EMERALD_DEEP, textAlign: "center" }, 280);
  b.txt(cert, 20, 130, "TPQ AL-IKHLAS", { fontStyle: "Bold", fontSize: 13, fill: AMBER_TEXT, textAlign: "center" }, 280);
  b.txt(cert, 20, 168, "Diberikan dengan bangga kepada:", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED, textAlign: "center" }, 280);
  b.txt(cert, 20, 198, "Raka Pratama", { fontStyle: "Bold", fontSize: 22, fill: TEXT_DARK, textAlign: "center" }, 280);
  b.txt(cert, 20, 240, "Menyelesaikan hafalan 37 dari 37 Surat Juz 30 dengan nilai Tajwid Sangat Baik.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_DARK, textAlign: "center" }, 280);
  b.txt(cert, 20, 314, "2 Desember 2026 • Kepala TPQ,", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED, textAlign: "center" }, 280);
  b.vec(cert, 118, 348, 84, 24, "M0 18 Q22 0 42 16 T84 6", { fill: "none", stroke: EMERALD_DEEP, strokeWeight: 2 });
  b.txt(cert, 20, 386, "Ust. H. Ahmad", { fontStyle: "Bold", fontSize: 13, fill: TEXT_DARK, textAlign: "center" }, 280);

  b.pill(d10, 20, 558, 320, 52, EMERALD_DEEP, "Simpan sebagai PDF Siap Cetak", "#FFFFFF", 13, "Bold", { cornerRadius: 16 }, "d10_save_pdf");
  b.pill(d10, 20, 622, 320, 50, GREEN_CTA, "Bagikan ke WhatsApp Orang Tua", "#FFFFFF", 13, "Bold", { cornerRadius: 16, effects: SHADOW_PILL }, "d10_wa");

  // D11 (with crisp doc_plus & book vector icons inside state circles!)
  b.txt(undefined, COL_X3[1], ROW_Y[1] - 26, "D11 • Kondisi Kosong (Baru Mulai)", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d11 = b.frame(undefined, COL_X3[1], ROW_Y[1], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D11_Kondisi_Kosong", "d11");
  b.headerWhite(d11, allIds, "Saat Belum Ada Data", "d11_back");

  const emp1 = b.frame(d11, 20, 76, 320, 304, { fill: BG_CARD, cornerRadius: 20, effects: SHADOW_CARD });
  b.iconBadge(emp1, 124, 24, 72, SOFT_BLUE, "doc_plus", INFO_BLUE);
  b.txt(emp1, 20, 112, "Belum Ada Data Anak", { fontStyle: "Bold", fontSize: 15.5, fill: TEXT_DARK, textAlign: "center" }, 280);
  b.txt(emp1, 20, 144, "Yuk masukkan santri pertama Anda. Ketik manual atau ambil dari Kontak HP.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED, textAlign: "center" }, 280);
  b.pill(emp1, 20, 224, 280, 50, GREEN_CTA, "+ Tambah Anak Pertama", "#FFFFFF", 13, "Bold", { cornerRadius: 14, effects: SHADOW_PILL }, "d11_add_first");

  const emp2 = b.frame(d11, 20, 398, 320, 250, { fill: BG_CARD, cornerRadius: 20, effects: SHADOW_CARD });
  b.iconBadge(emp2, 130, 20, 60, SOFT_EMERALD, "book", GREEN_TEXT);
  b.txt(emp2, 20, 94, "Belum Ada Catatan Pembantu", { fontStyle: "Bold", fontSize: 14.5, fill: TEXT_DARK, textAlign: "center" }, 280);
  b.txt(emp2, 20, 124, "Minta santri senior menekan 'Kirim ke HP Ustadz' setelah menyimak.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED, textAlign: "center" }, 280);
  b.pill(emp2, 20, 184, 280, 48, SOFT_BLUE, "Terima File dari Pembantu", INFO_BLUE, 12.5, "Bold", { cornerRadius: 12 }, "d11_terima_pembantu");

  // D12 (Friendly non-jargon error & copy recovery)
  b.txt(undefined, COL_X3[2], ROW_Y[1] - 26, "D12 • Pesan Gagal Ramah Awam", { fontStyle: "SemiBold", fontSize: 13.5, fill: TEXT_DARK });
  const d12 = b.frame(undefined, COL_X3[2], ROW_Y[1], 360, 760, { fill: BG_SCREEN, cornerRadius: 34, clip: true, effects: SHADOW_PHONE }, "D12_Pesan_Gagal_Ramah", "d12");
  b.headerWhite(d12, allIds, "Bantuan & Pesan", "d12_back");

  const err1 = b.frame(d12, 20, 74, 320, 200, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD, stroke: CORAL, strokeWeight: 1.5 });
  b.pill(err1, 16, 12, 212, 28, SOFT_CORAL, "Pesan Transfer Tidak Cocok", CORAL_TEXT, 12, "Bold", { cornerRadius: 8, name: "BadgeErr1" });
  b.txt(err1, 16, 48, "Nominal masuk tidak cocok dengan tagihan manapun.", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_DARK }, 288);
  b.txt(err1, 16, 92, "Saran: Cek pengirim atau tandai lunas manual.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED }, 288);
  b.pill(err1, 16, 136, 288, 48, EMERALD_DEEP, "Buka Daftar & Tandai Manual", "#FFFFFF", 12.5, "Bold", { cornerRadius: 10 }, "d12_manual_infaq");

  const err2 = b.frame(d12, 20, 286, 320, 200, { fill: BG_CARD, cornerRadius: 18, effects: SHADOW_CARD, stroke: GOLD_FAB, strokeWeight: 1.5 });
  b.pill(err2, 16, 12, 218, 28, SOFT_GOLD, "WhatsApp Tidak Ditemukan", AMBER_TEXT, 12, "Bold", { cornerRadius: 8, name: "BadgeErr2" });
  b.txt(err2, 16, 48, "HP ini belum memasang WhatsApp / WA Business.", { fontStyle: "Bold", fontSize: 12.5, fill: TEXT_DARK }, 288);
  b.txt(err2, 16, 92, "Tenang: teks sudah disalin otomatis ke papan ketik.", { fontStyle: "Regular", fontSize: 12.5, fill: TEXT_MUTED }, 288);
  b.pill(err2, 16, 136, 288, 48, SOFT_GOLD, "Salin Teks Laporan Lagi", AMBER_TEXT, 12.5, "Bold", { cornerRadius: 10 }, "d12_copy_wa");

  const err3 = b.frame(d12, 20, 498, 320, 200, { fill: SOFT_EMERALD, cornerRadius: 18, stroke: GREEN_CTA, strokeWeight: 1.5 });
  b.pill(err3, 16, 12, 224, 28, BG_CARD, "QRIS Dialihkan Mode Aman", GREEN_TEXT, 12, "Bold", { cornerRadius: 8, name: "BadgeErr3" });
  b.txt(err3, 16, 48, "Bank belum mendukung nominal otomatis. Memakai QRIS Statis Asli agar lancar.", { fontStyle: "SemiBold", fontSize: 12.5, fill: GREEN_TEXT }, 288);
  b.pill(err3, 16, 136, 288, 48, GREEN_CTA, "Mengerti, Lanjutkan ✓", "#FFFFFF", 12.5, "Bold", { cornerRadius: 10 }, "d12_ok");

  b.flowArrow(COL_X3[0] + 368, ROW_Y[0] + 360, COL_X3[1] - 8, "Pilih Bacaan");
  b.flowArrow(COL_X3[1] + 368, ROW_Y[0] + 360, COL_X3[2] - 8, "Ubah / Batal");
  b.flowArrow(COL_X3[0] + 368, ROW_Y[1] + 360, COL_X3[1] - 8, "Kosong");
  b.flowArrow(COL_X3[1] + 368, ROW_Y[1] + 360, COL_X3[2] - 8, "Pesan Ramah");

  b.flushTokenBinds(allIds);
  return b;
}

// =========================================================================
// UNIFIED CROSS-PAGE + INTRA-PAGE + OVERLAY PROTOTYPE INTEGRATION
// =========================================================================
function buildFullPrototypeIntegration(ids) {
  const b = new Builder();
  b.add("proto.settings", { device: "Custom size", width: 360, height: 760, background: BG_CANVAS });

  b.add("proto.flow.add", { start: ids.p5_root, name: "0. Peta Alur Semua Peran (Klik Kotak Layar)" });
  b.add("proto.flow.add", { start: ids.d1, name: "1. Mulai Pertama Kali (Onboarding D1 → Semua Peran)" });
  b.add("proto.flow.add", { start: ids.a1, name: "2. Peran Kepala / Bendahara (A1–A5 ↔ D2–D6)" });
  b.add("proto.flow.add", { start: ids.u1, name: "3. Peran Ustadz Penyimak (U1–U5 ↔ D7–D8)" });
  b.add("proto.flow.add", { start: ids.w1, name: "4. Peran Wali Santri (W1 → D9 → W2–W4 → D10)" });
  b.add("proto.flow.add", { start: ids.s1, name: "5. Peran Santri Senior (S1–S3 → U4)" });

  const navLinks = [
    ["d1_admin", "a1"],
    ["d1_start", "a1"],
    ["d1_demo", "a1"],
    ["d1_ustadz", "u1"],
    ["d1_mentor", "s1"],
    ["d1_csv", "a2"],
    ["d1_kontak", "a2"],

    ["a1_avatar", "d1"],
    ["a1_m_data", "a2"],
    ["a1_m_infaq", "a3"],
    ["a1_m_kas", "a4"],
    ["a1_m_jadwal", "a5"],
    ["a1_alert", "d5"],
    ["a1_nav_fab", "d4"],
    ["a1_nav_right", "a5"],
    ["a2_next", "a3"],
    ["a2_add", "d2"],
    ["a2_search", "a2"],
    ["a2_child_1", "d2"],
    ["a2_child_2", "d2"],
    ["a2_child_3", "d2"],
    ["a2_csv", "d11"],
    ["a2_mentor", "s1"],
    ["a3_kas", "a4"],
    ["a3_search", "d3"],
    ["a3_nav_left", "a1"],
    ["a3_nav_fab", "d4"],
    ["a3_nav_right", "a5"],
    ["a3_paste", "d3"],
    ["a3_qris", "d3"],
    ["a4_masuk_pill", "d4"],
    ["a4_keluar_pill", "d4"],
    ["a4_add_kas", "d4"],
    ["a4_lock_card", "d4"],
    ["a4_pin_badge", "d4"],
    ["a4_next", "a5"],
    ["a4_nav_left", "a1"],
    ["a4_nav_fab", "d4"],
    ["a4_nav_right", "a5"],
    ["a5_pilih_pengganti", "d5"],
    ["a5_tpl_wa", "d5"],
    ["a5_bak_hp", "d6"],
    ["a5_bak_drive", "d6"],
    ["a5_nav_left", "a1"],
    ["a5_nav_fab", "d4"],

    ["u1_absen", "u2"],
    ["u1_search", "d7"],
    ["u1_murajaah", "u5"],
    ["u1_raka", "u3"],
    ["u1_dimas", "u5"],
    ["u1_bima", "u4"],
    ["u1_nisa", "u3"],
    ["u1_nav_fab", "u3"],
    ["u1_nav_right", "u4"],
    ["u2_badge", "u1"],
    ["u2_save", "u1"],
    ["u3_materi", "d7"],
    ["u3_undo", "u5"],
    ["u3_save", "w1"],
    ["u3_media", "d12"],
    ["u4_terima", "d11"],
    ["u4_ok", "u1"],
    ["u4_edit", "d8"],
    ["u4_add_new", "d2"],
    ["u4_nav_left", "u1"],
    ["u4_nav_fab", "u3"],
    ["u5_ulang_btn", "u3"],
    ["u5_raka_ulang", "u3"],
    ["u5_edit", "d8"],
    ["u5_cancel", "d8"],

    ["w1_open_rapor", "d9"],
    ["w1_open_infaq", "w4"],
    ["d9_open", "w2"],
    ["w2_next_map", "w3"],
    ["w2_next_infaq", "w4"],
    ["w3_piagam", "d10"],

    ["s1_terima", "d11"],
    ["s1_bima", "s2"],
    ["s1_aisyah", "s2"],
    ["s1_fikri", "s2"],
    ["s1_new_jr", "s2"],
    ["s1_kirim", "s3"],
    ["s1_send_btn", "s3"],
    ["s2_save", "s3"],
    ["s3_send_wa", "u4"],

    ["d2_save", "a2"],
    ["d3_qris_err", "d12"],
    ["d3_next", "a3"],
    ["d4_save_kas", "a4"],
    ["d5_tetapkan", "a5"],
    ["d5_next", "a5"],
    ["d7_row_1", "u3"],
    ["d7_row_2", "u3"],
    ["d7_row_3", "u3"],
    ["d7_row_4", "u3"],
    ["d7_next", "u3"],
    ["d8_save_edit", "u1"],
    ["d8_confirm_del", "u1"],
    ["d8_cancel_del", "u5"],
    ["d10_wa", "w1"],
    ["d11_add_first", "d2"],
    ["d11_terima_pembantu", "u4"],
    ["d12_manual_infaq", "a3"],
    ["d12_ok", "d3"],

    ["ov_pin_goto_a4", "a4"],
    ["ov_lulus_ok", "a2"],
    ["ov_restore_ok", "a1"],
    ["ov_sync_goto_u4", "u4"],
    ["ov_guru_add", "d5"],
    ["ov_web_goto_d9", "d9"],

    // Page 5 Role Card & Bottom Bar Jump Links (all >= 48dp!)
    ["map_a1", "a1"],
    ["map_a2", "a2"],
    ["map_a3", "a3"],
    ["map_a4", "a4"],
    ["map_a5", "a5"],
    ["map_u1", "u1"],
    ["map_u2", "u2"],
    ["map_u3", "u3"],
    ["map_u4", "u4"],
    ["map_u5", "u5"],
    ["map_w1", "w1"],
    ["map_d9", "d9"],
    ["map_w2", "w2"],
    ["map_w4", "w4"],
    ["map_s1", "s1"],
    ["map_s2", "s2"],
    ["map_s3", "s3"],
    ["map_btn_d1", "d1"],
    ["map_btn_d2", "d2"],
    ["map_btn_d3", "d3"],
    ["map_btn_d4", "d4"],
    ["map_btn_d5", "d5"],
    ["map_btn_d6", "d6"],
    ["map_btn_d7", "d7"],
    ["map_btn_d8", "d8"],
    ["map_btn_d10", "d10"],
    ["map_btn_d11", "d11"],
    ["map_btn_d12", "d12"],
    ["map_btn_w3", "w3"],
  ];

  for (const [srcTag, dstTag] of navLinks) {
    if (!ids[srcTag] || !ids[dstTag]) {
      throw new Error(`Missing link tag: ${srcTag}=${ids[srcTag]} -> ${dstTag}=${ids[dstTag]}`);
    }
    b.add("proto.interaction.add", {
      id: ids[srcTag],
      trigger: { type: "onClick" },
      action: { type: "navigate", dest: ids[dstTag] },
      transition: { type: "smartAnimate", durationMs: 240, easing: "easeInOut" },
    });
  }

  const overlayLinks = [
    ["a2_guru_tarif", "ov_guru_tarif"],
    ["a3_prev_bln", "ov_aksi_ok"],
    ["a3_next_bln", "ov_aksi_ok"],
    ["a3_gen_bill", "ov_aksi_ok"],
    ["a3_send_wa", "ov_wa_reminder"],
    ["a4_export_kas", "ov_aksi_ok"],
    ["a5_panduan_web", "ov_rapor_web_gas"],
    ["w4_save_qris", "ov_qris_galeri"],
    ["w4_send_bukti", "ov_bukti_wa"],
    ["d2_nonaktif", "ov_confirm_lulus"],
    ["d3_qris_ok", "ov_aksi_ok"],
    ["d3_scan_qris", "ov_scan_qris"],
    ["d4_pin_verify", "ov_pin_ok"],
    ["d5_tag_1", "ov_aksi_ok"],
    ["d5_tag_2", "ov_aksi_ok"],
    ["d5_tag_3", "ov_aksi_ok"],
    ["d6_pick_hp", "ov_aksi_ok"],
    ["d6_pick_drive", "ov_sync_status"],
    ["d6_restore", "ov_confirm_restore"],
    ["d10_save_pdf", "ov_piagam_pdf"],
    ["d12_copy_wa", "ov_aksi_ok"],
    ["u4_merge", "ov_aksi_ok"],
    ["s3_send_qs", "ov_sync_status"],
  ];

  for (const [srcTag, ovTag] of overlayLinks) {
    if (!ids[srcTag] || !ids[ovTag]) {
      throw new Error(`Missing overlay tag: ${srcTag}=${ids[srcTag]} -> ${ovTag}=${ids[ovTag]}`);
    }
    b.add("proto.interaction.add", {
      id: ids[srcTag],
      trigger: { type: "onClick" },
      action: { type: "openOverlay", dest: ids[ovTag], position: "center", close_on_outside: true, background: "#062A1F80" },
    });
  }

  b.add("proto.interaction.add", {
    id: ids["ov_wa_open"],
    trigger: { type: "onClick" },
    action: { type: "closeOverlay" },
  });

  const backTags = [
    "a2_back", "a3_back", "a4_back", "a5_back",
    "u2_back", "u3_back", "u4_back", "u5_back",
    "w2_back", "w3_back", "w4_back",
    "s2_back", "s3_back",
    "d2_back", "d3_back", "d4_back", "d5_back", "d6_back",
    "d7_back", "d8_back", "d9_back", "d10_back", "d11_back", "d12_back",
  ];
  for (const bk of backTags) {
    if (!ids[bk]) throw new Error(`Missing back tag: ${bk}`);
    b.add("proto.interaction.add", {
      id: ids[bk],
      trigger: { type: "onClick" },
      action: { type: "back" },
    });
  }

  return b;
}

// =========================================================================
// RUNNER
// =========================================================================
const p = spawn("node", [LAUNCHER, "8080"], { stdio: ["pipe", "pipe", "pipe"] });
let buf = "";
let msgId = 0;
const pending = new Map();

p.stdout.on("data", (d) => {
  buf += d.toString();
  const lines = buf.split("\n");
  buf = lines.pop();
  for (const line of lines) {
    if (!line.trim()) continue;
    const msg = JSON.parse(line);
    if (msg.id && pending.has(msg.id)) {
      const { resolve, reject } = pending.get(msg.id);
      pending.delete(msg.id);
      if (msg.error) reject(new Error(JSON.stringify(msg.error)));
      else resolve(msg.result);
    }
  }
});
p.stderr.on("data", (d) => process.stderr.write(d));

function callRpc(method, params) {
  const id = ++msgId;
  return new Promise((resolve, reject) => {
    pending.set(id, { resolve, reject });
    p.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
  });
}

function callTool(name, args) {
  return callRpc("tools/call", { name, arguments: args }).then((res) => {
    if (res.isError) throw new Error(`${name} failed: ${res.content?.[0]?.text}`);
    return res;
  });
}

async function execBatch(label, builder, allIds) {
  const res = await callTool("batch", { label, commands: builder.cmds });
  const arr = JSON.parse(res.content[0].text);
  for (const [tag, idx] of Object.entries(builder.tags)) {
    allIds[tag] = arr[idx].id;
  }
  return arr;
}

try {
  await callRpc("initialize", {
    protocolVersion: "2024-11-05",
    capabilities: {},
    clientInfo: { name: "tpq-integrated", version: "7.0-tpq-promax" },
  });
  p.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");

  const pgRes = await callTool("run_command", { command: "page.list", params: {} });
  const pages = JSON.parse(pgRes.content[0].text);
  for (let i = pages.length - 1; i >= 1; i--) {
    await callTool("run_command", { command: "page.delete", params: { id: pages[i].id } });
  }
  await callTool("run_command", { command: "page.select", params: { index: 0 } });
  await callTool("run_command", { command: "select.all", params: {} });
  try { await callTool("run_command", { command: "edit.delete", params: {} }); } catch {}

  const varRes = await callTool("run_command", { command: "variable.list", params: {} });
  const varData = JSON.parse(varRes.content[0].text);
  const cols = varData.collections || varData.variableCollections || [];
  for (const c of cols) {
    try { await callTool("run_command", { command: "variable.deleteCollection", params: { collection: c.id } }); } catch {}
  }

  const allIds = {};
  await execBatch("Design Tokens", buildTokens(), allIds);
  console.log("Tokens OK");

  const pageFactories = [
    ["Page 0: Components, Variants & Overlays", () => buildPage0Components(allIds), "page0_komponen_token.png"],
    ["Page 1: Role 1 Admin", () => buildRole1Admin(allIds), "role1_kepala_admin.png"],
    ["Page 2: Role 2 Ustadz", () => buildRole2Ustadz(allIds), "role2_ustadz.png"],
    ["Page 3: Role 3 Wali", () => buildRole3Wali(allIds), "role3_wali_santri.png"],
    ["Page 4: Role 4 Mentor", () => buildRole4Mentor(allIds), "role4_santri_senior.png"],
    ["Page 5: Interactive Cross-Role Flow Map", () => buildCrossRoleMap(allIds), "role5_alur_semua_peran.png"],
    ["Page 6: Onboarding & Detail Kepala", () => buildPage6(allIds), "page6_onboarding_detail_kepala.png"],
    ["Page 7: Sub-Layar & Kondisi", () => buildPage7(allIds), "page7_sublayar_kondisi.png"],
  ];

  let totalBound = 0;
  for (const [lbl, makeBuilder, png] of pageFactories) {
    const bld = makeBuilder();
    totalBound += bld.boundCount;
    await execBatch(lbl, bld, allIds);
    console.log(`${lbl} OK (${bld.cmds.length} cmds, ${bld.boundCount} token bindings)`);
    const shot = await callTool("screenshot", { maxSize: 1600 });
    const img = shot.content.find((c) => c.type === "image");
    if (img) fs.writeFileSync(path.join(OUT_DIR, png), Buffer.from(img.data, "base64"));
  }

  const bProto = buildFullPrototypeIntegration(allIds);
  await execBatch("Cross-Page Prototype, Overlays & Interactive Flow Map", bProto, allIds);
  console.log(`Prototype Integration OK (${bProto.cmds.length} cmds, total token bindings across pages: ${totalBound})`);

  await callTool("run_command", { command: "variable.export", params: { format: "dart", path: OUT_DART } });
  console.log("Export Dart Tokens OK:", OUT_DART);

  await callTool("run_command", { command: "page.select", params: { index: 5 } });
  const saveRes = await callTool("save_file", { path: OUT_FIGCRAFT });
  console.log("SAVE_OK:", saveRes.content[0].text);

  p.kill();
  process.exit(0);
} catch (err) {
  console.error("BUILD_FAILED:", err);
  p.kill();
  process.exit(1);
}
