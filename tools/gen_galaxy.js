// Generates apps/galaxy/galaxy.sico: a Sico program that builds a deterministic
// spiral galaxy bitmap (BGRA8) and shows it in a real sico:script/ui@1 window.
//
// The galaxy is an analytic per-pixel model using only integer arithmetic
// (v0 has no floats/trig): integer sqrt, an octant atan2 in fixed-point turns,
// and a quantized palette snapped to v0-reachable byte values.
//
// v0 constraints honored here (all verified against the real compiler):
//   * no `* / & ^ % ? : && >` operators, no unchecked `+`/`-`; every operation
//     goes through I64.checked_* / I64.bit_* helpers (emitted below).
//   * no u8 literal; a byte is the k-th byte of a UTF-8 scalar literal.
//   * comparisons via I64.less_than / I64.equal; branches via if/else.
//
// Usage: node gen_galaxy.js [--w 480] [--h 300] [--out ../../apps/galaxy/galaxy.sico]
const fs = require('fs');
const path = require('path');

// ---- byte encoding (identical to palette_test.js) ----
function byteSource(v) {
  if (v === 0) return { lit: '\\0', k: 0 };
  if (v === 9) return { lit: '\\t', k: 0 };
  if (v === 10) return { lit: '\\n', k: 0 };
  if (v === 13) return { lit: '\\r', k: 0 };
  if (v >= 0x20 && v <= 0x7E) return { lit: String.fromCharCode(v), k: 0 };
  if (v >= 0x80 && v <= 0xBF) return { lit: String.fromCharCode(0x00C0 + (v - 0x80)), k: 1 };
  if (v >= 0xC2 && v <= 0xDF) return { lit: String.fromCodePoint((v - 0xC0) << 6), k: 0 };
  if (v >= 0xE0 && v <= 0xEF) {
    let cp = ((v - 0xE0) << 12) | 0x800;
    if (cp >= 0xD800 && cp <= 0xDFFF) cp = 0xD000;
    return { lit: String.fromCodePoint(cp), k: 0 };
  }
  if (v >= 0xF0 && v <= 0xF4) {
    let cp = (v - 0xF0) << 18;
    if (cp < 0x10000) cp |= 0x10000;
    return { lit: String.fromCodePoint(cp), k: 0 };
  }
  return null;
}
const LEVELS = [];
for (let v = 0; v < 256; v++) if (byteSource(v)) LEVELS.push(v);
function snap(v) {
  let best = LEVELS[0];
  for (const l of LEVELS) if (Math.abs(l - v) < Math.abs(best - v)) best = l;
  return best;
}
// Escapes a byte-source literal for embedding in a sico string token. The
// byteSource escape sequences (\0 \t \n \r) are already 2-char escape text and
// must be kept verbatim; a raw '"' or '\' needs escaping (the lexer supports
// \" and \\ and unquote() decodes them back).
function escLit(lit) {
  if (lit === '\\0' || lit === '\\t' || lit === '\\n' || lit === '\\r') return lit;
  return lit.replace(/\\/g, '\\\\').replace(/"/g, '\\"');
}
function utf8Bytes(ch) { return [...Buffer.from(ch, 'utf8')]; }
for (let v = 0; v < 256; v++) {
  const s = byteSource(v);
  if (s) {
    if (s.lit === '\\0' || s.lit === '\\t' || s.lit === '\\n' || s.lit === '\\r') continue;
    const enc = utf8Bytes(s.lit);
    if (enc[s.k] !== v) throw new Error(`byte ${v}: ${enc} k=${s.k}`);
  }
}

// ---- palette ----
// 32 luminance levels x 3 hues + 2 star entries = 98 palette entries.
// The luminance ramp snaps each channel to the v0-reachable byte set, so the
// darkest levels (byte range 0x0E..0x1F is unreachable) collapse to the same
// few values; ordered dithering (emitBayer) breaks up the residual banding.
const LEVELS_PER_HUE = 32;
const SPACE = [13, 10, 9, 244];
const CYAN = [131, 124, 0, 244];
const WARM = [218, 236, 244, 244];
const CORE = [238, 244, 244, 244];
const STAR_DIM = [150, 150, 150, 244];
const STAR_BRIGHT = [244, 244, 244, 244];
function lerpSnap(a, b, t) { return a.map((x, i) => snap(Math.round(x + (b[i] - x) * t))); }
const colors = [];
const targets = [CYAN, WARM, CORE];
for (let l = 0; l < LEVELS_PER_HUE; l++) for (let h = 0; h < 3; h++) colors.push(lerpSnap(SPACE, targets[h], l / (LEVELS_PER_HUE - 1)));
colors.push(STAR_DIM);    // 96
colors.push(STAR_BRIGHT); // 97

function emitPalette() {
  const values = [...new Set(colors.flat())].sort((a, b) => a - b);
  for (const v of values) if (byteSource(v) === null) throw new Error(`unproducible ${v}`);
  const L = [];
  L.push('/// v0 byte producer: no u8 literal, so a byte is the k-th byte of a');
  L.push('/// UTF-8 scalar literal. Unproducible values are never requested.');
  L.push('function byte_at_index(t: Text, k: U64) returns Bytes:');
  L.push('  match sico.bytes.slice(sico.text.encode(t), k, U64.literal(1)):');
  L.push('    case ok(b):');
  L.push('      return b');
  L.push('    case error(_):');
  L.push('      return sico.text.encode(" ")');
  L.push('  end match');
  L.push('end function');
  L.push('');
  L.push('function byte(v: I64) returns Bytes:');
  for (const v of values) {
    const { lit, k } = byteSource(v);
    L.push(`  if I64.equal(v, I64.literal(${v})):`);
    L.push(`    return byte_at_index("${escLit(lit)}", U64.literal(${k}))`);
    L.push('  end if');
  }
  L.push('  return byte_at_index(" ", U64.literal(0))');
  L.push('end function');
  L.push('');
  for (let i = 0; i < colors.length; i++) {
    const [b, g, r, a] = colors[i];
    L.push(`function palette_${i}() returns Bytes:`);
    L.push(`  let b = byte(I64.literal(${b}))`);
    L.push(`  let g = byte(I64.literal(${g}))`);
    L.push(`  let r = byte(I64.literal(${r}))`);
    L.push(`  let a = byte(I64.literal(${a}))`);
    L.push('  return sico.bytes.concat(sico.bytes.concat(b, g), sico.bytes.concat(r, a))');
    L.push('end function');
    L.push('');
  }
  L.push('function build_palette() returns Bytes:');
  for (let i = 0; i < colors.length; i++) {
    if (i === 0) L.push(`  let p = palette_${i}()`);
    else L.push(`  set p = sico.bytes.concat(p, palette_${i}())`);
  }
  L.push('  return p');
  L.push('end function');
  return L.join('\n') + '\n';
}

// ---- I64 checked-arithmetic helpers (v0 has no infix operators) ----
function emitArith() {
  const L = [];
  L.push('/// I64 wrappers over the checked intrinsics. v0 forbids infix');
  L.push('/// arithmetic, so every op is an explicit intrinsic call. The values');
  L.push('/// used by the galaxy never overflow (see README), but a checked');
  L.push('/// failure degrades to a safe 0 instead of trapping.');
  L.push('function iadd(a: I64, b: I64) returns I64:');
  L.push('  match I64.checked_add(a, b):');
  L.push('    case ok(v):');
  L.push('      return v');
  L.push('    case error(_):');
  L.push('      return I64.literal(0)');
  L.push('  end match');
  L.push('end function');
  L.push('');
  L.push('function isub(a: I64, b: I64) returns I64:');
  L.push('  match I64.checked_sub(a, b):');
  L.push('    case ok(v):');
  L.push('      return v');
  L.push('    case error(_):');
  L.push('      return I64.literal(0)');
  L.push('  end match');
  L.push('end function');
  L.push('');
  L.push('function imul(a: I64, b: I64) returns I64:');
  L.push('  match I64.checked_mul(a, b):');
  L.push('    case ok(v):');
  L.push('      return v');
  L.push('    case error(_):');
  L.push('      return I64.literal(0)');
  L.push('  end match');
  L.push('end function');
  L.push('');
  L.push('function idiv(a: I64, b: I64) returns I64:');
  L.push('  match I64.checked_div(a, b):');
  L.push('    case ok(v):');
  L.push('      return v');
  L.push('    case error(_):');
  L.push('      return I64.literal(0)');
  L.push('  end match');
  L.push('end function');
  L.push('');
  L.push('/// n + 1, clamped (bounded loops never overflow in practice).');
  L.push('function istep(n: I64) returns I64:');
  L.push('  return iadd(n, I64.literal(1))');
  L.push('end function');
  L.push('');
  return L.join('\n') + '\n';
}

// ---- image geometry ----
function emitGeometry(w, h) {
  const L = [];
  L.push('/// Preview edge in pixels. The generated image is W*H*4 BGRA8 bytes.');
  L.push('function IMG_W() returns I64:');
  L.push(`  return I64.literal(${w})`);
  L.push('end function');
  L.push('function IMG_H() returns I64:');
  L.push(`  return I64.literal(${h})`);
  L.push('end function');
  L.push('');
  return L.join('\n') + '\n';
}

// ---- isqrt + atan2 (all I64, no division by zero possible) ----
function emitMath() {
  const L = [];
  L.push('/// Floor integer square root of a non-negative i64 <= 2^18. Binary');
  L.push('/// search with lo^2 <= n < (hi+1)^2; hi=512 is a safe bound for the');
  L.push('/// galaxy radius (< 2^9).');
  L.push('function isqrt(n: I64) returns I64:');
  L.push('  let lo = I64.literal(0)');
  L.push('  let hi = I64.literal(512)');
  L.push('  while I64.less_than(lo, hi):');
  L.push('    let mid = idiv(iadd(iadd(lo, hi), I64.literal(1)), I64.literal(2))');
  L.push('    if I64.less_than(n, imul(mid, mid)):');
  L.push('      set hi = isub(mid, I64.literal(1))');
  L.push('    else:');
  L.push('      set lo = mid');
  L.push('    end if');
  L.push('  end while');
  L.push('  return lo');
  L.push('end function');
  L.push('');
  L.push('/// atan2(dy, dx) as a fraction of a full turn in Q16 (1 turn = 65536).');
  L.push('/// Octant decomposition; the [0, pi/4] angle uses 3*y*x/(2*x*x+y*y)');
  L.push('/// scaled so 45 degrees maps to exactly 8192 (1/8 turn).');
  L.push('function atan2_turn(dx: I64, dy: I64) returns I64:');
  L.push('  if I64.equal(dx, I64.literal(0)):');
  L.push('    if I64.less_than(dy, I64.literal(0)):');
  L.push('      return I64.literal(49152)');
  L.push('    end if');
  L.push('    if I64.less_than(I64.literal(0), dy):');
  L.push('      return I64.literal(16384)');
  L.push('    end if');
  L.push('    return I64.literal(0)');
  L.push('  end if');
  L.push('  let oct = I64.literal(0)');
  L.push('  let x = dx');
  L.push('  let y = dy');
  L.push('  if I64.less_than(y, I64.literal(0)):');
  L.push('    set y = isub(I64.literal(0), y)');
  L.push('    set oct = I64.literal(4)');
  L.push('  end if');
  L.push('  if I64.less_than(x, I64.literal(0)):');
  L.push('    set x = isub(I64.literal(0), x)');
  L.push('    set oct = iadd(oct, I64.literal(2))');
  L.push('  end if');
  L.push('  if I64.less_than(x, y):');
  L.push('    let t = x');
  L.push('    set x = y');
  L.push('    set y = t');
  L.push('    set oct = iadd(oct, I64.literal(1))');
  L.push('  end if');
  L.push('  if I64.equal(x, I64.literal(0)):');
  L.push('    return imul(oct, I64.literal(8192))');
  L.push('  end if');
  L.push('  let num = imul(imul(imul(I64.literal(3), y), x), I64.literal(8192))');
  L.push('  let den = iadd(imul(I64.literal(2), imul(x, x)), imul(y, y))');
  L.push('  let frac = idiv(num, den)');
  L.push('  // The octant reflections (sign flips + a 45-degree swap) map the');
  L.push('  // first-octant angle `frac` back to the true angle. They do NOT');
  L.push('  // simply add oct*8192: the swap octants fold the angle, so the');
  L.push('  // true angle is base +/- frac around each octant boundary.');
  L.push('  if I64.equal(oct, I64.literal(0)):');
  L.push('    return frac');
  L.push('  end if');
  L.push('  if I64.equal(oct, I64.literal(1)):');
  L.push('    return isub(I64.literal(16384), frac)');
  L.push('  end if');
  L.push('  if I64.equal(oct, I64.literal(2)):');
  L.push('    return isub(I64.literal(32768), frac)');
  L.push('  end if');
  L.push('  if I64.equal(oct, I64.literal(3)):');
  L.push('    return iadd(I64.literal(16384), frac)');
  L.push('  end if');
  L.push('  if I64.equal(oct, I64.literal(4)):');
  L.push('    return isub(I64.literal(65536), frac)');
  L.push('  end if');
  L.push('  if I64.equal(oct, I64.literal(5)):');
  L.push('    return iadd(I64.literal(49152), frac)');
  L.push('  end if');
  L.push('  if I64.equal(oct, I64.literal(6)):');
  L.push('    return iadd(I64.literal(32768), frac)');
  L.push('  end if');
  L.push('  return isub(I64.literal(49152), frac)');
  L.push('end function');
  L.push('');
  return L.join('\n') + '\n';
}

// ---- 4x4 ordered dither (Bayer) ----
function emitBayer() {
  const L = [];
  L.push('/// 4x4 ordered-dither (Bayer) matrix value 0..15 at (x&3, y&3).');
  L.push('/// Pure integer and deterministic; breaks up 32-level banding.');
  L.push('function bayer(px: I64, py: I64) returns I64:');
  const B = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
  ];
  for (let py = 0; py < 4; py++) {
    L.push(`  if I64.equal(py, I64.literal(${py})):`);
    for (let px = 0; px < 4; px++) {
      L.push(`    if I64.equal(px, I64.literal(${px})):`);
      L.push(`      return I64.literal(${B[py][px]})`);
      L.push('    end if');
    }
    L.push('  end if');
  }
  L.push('  return I64.literal(0)');
  L.push('end function');
  L.push('');
  return L.join('\n') + '\n';
}

// ---- per-pixel palette index (I64 0..97) ----
function emitPixelIndex() {
  const L = [];
  L.push('/// Maps one pixel to a palette index (deterministic in x,y,seed).');
  L.push('/// Returns 0..95 for the l*3+h grid, 96/97 for dim/bright stars.');
  L.push('function palette_index(x: I64, y: I64, seed: I64) returns I64:');
  L.push('  let cx = idiv(IMG_W(), I64.literal(2))');
  L.push('  let cy = idiv(IMG_H(), I64.literal(2))');
  L.push('  let dx = isub(x, cx)');
  L.push('  let dy = isub(y, cy)');
  L.push('  let r2 = iadd(imul(dx, dx), imul(dy, dy))');
  L.push('  let r = isqrt(r2)');
  L.push('  let turn = atan2_turn(dx, dy)');
  L.push('');
  L.push('  // Star hash: two xor-shift rounds plus an odd multiply so the low');
  L.push('  // bits are non-linear in x,y (a plain x*c product is linear mod 2^k');
  L.push('  // and would give a regular lattice). No value overflows i64.');
  L.push('  let h0 = I64.bit_xor(I64.bit_xor(imul(x, I64.literal(73856093)), imul(y, I64.literal(83492791))), imul(seed, I64.literal(19349663)))');
  L.push('  let h1 = I64.bit_xor(h0, I64.shr(h0, I64.literal(13)))');
  L.push('  let h2 = I64.bit_xor(h1, I64.shr(h1, I64.literal(17)))');
  L.push('  let h3 = imul(h2, I64.literal(40535))');
  L.push('');
  L.push('  // Core glow, continuous rational falloff (no r2/160 ring steps):');
  L.push('  // intensity in levels*16 fixed point, 496 = 31 levels at r2 = 0,');
  L.push('  // fading to ~0 by r ~ 50. 148800 = 496 * 300.');
  L.push('  let core4 = idiv(I64.literal(148800), iadd(I64.literal(300), r2))');
  L.push('');
  L.push('  // Two spiral arms. phase peak at frac = 0; d is the distance from');
  L.push('  // the nearest peak (0..32768). Quadratic profile is continuous.');
  L.push('  let twist = iadd(I64.literal(600), I64.bit_and(seed, I64.literal(63)))');
  L.push('  let phase = isub(imul(I64.literal(2), turn), imul(r, twist))');
  L.push('  let frac = I64.bit_and(phase, I64.literal(65535))');
  L.push('  let d = frac');
  L.push('  if I64.less_than(I64.literal(32768), frac):');
  L.push('    set d = isub(I64.literal(65536), frac)');
  L.push('  end if');
  L.push('  // arm4 = 416 * w * w / (17408 * 17408), 0..416 (peak 26 levels),');
  L.push('  // quadratic and 0 at the d = 17408 boundary (no hard step).');
  L.push('  // 303038464 = 17408 * 17408.');
  L.push('  let arm4 = I64.literal(0)');
  L.push('  if I64.less_than(d, I64.literal(17408)):');
  L.push('    let w = isub(I64.literal(17408), d)');
  L.push('    set arm4 = idiv(imul(imul(w, w), I64.literal(416)), I64.literal(303038464))');
  L.push('  end if');
  L.push('');
  L.push('  // Sparse stars only in genuinely dark regions (outside both the arm');
  L.push('  // support and the core glow). (h3 & 4095) > 4080 is ~0.37% of pixels.');
  L.push('  let star = I64.literal(0)');
  L.push('  if I64.less_than(I64.literal(4080), I64.bit_and(h3, I64.literal(4095))):');
  L.push('    if I64.equal(arm4, I64.literal(0)):');
  L.push('      if I64.less_than(core4, I64.literal(17)):');
  L.push('        set star = I64.literal(1)');
  L.push('      end if');
  L.push('    end if');
  L.push('  end if');
  L.push('  if I64.equal(star, I64.literal(1)):');
  L.push('    // ~12% of stars are bright, the rest dim.');
  L.push('    if I64.less_than(I64.bit_and(I64.shr(h3, I64.literal(12)), I64.literal(255)), I64.literal(32)):');
  L.push('      return I64.literal(97)');
  L.push('    end if');
  L.push('    return I64.literal(96)');
  L.push('  end if');
  L.push('');
  L.push('  // Hue: 2 = white core, 0 = cyan arm, 1 = warm faint glow. The white');
  L.push('  // core threshold (core4 >= 400) is r2 <= 72, a small bright blob.');
  L.push('  let hue = I64.literal(1)');
  L.push('  if I64.less_than(I64.literal(400), core4):');
  L.push('    set hue = I64.literal(2)');
  L.push('  else:');
  L.push('    if I64.less_than(I64.literal(0), arm4):');
  L.push('      set hue = I64.literal(0)');
  L.push('    end if');
  L.push('  end if');
  L.push('');
  L.push('  // Ordered dithering of the continuous intensity (levels*16 fixed');
  L.push('  // point) to 32 discrete levels: e = (I4*2 + 2*bayer + 1) / 32. The');
  L.push('  // dark background (I4 = 0) stays exactly level 0.');
  L.push('  let I4 = core4');
  L.push('  if I64.less_than(I4, arm4):');
  L.push('    set I4 = arm4');
  L.push('  end if');
  L.push('  let px = I64.bit_and(x, I64.literal(3))');
  L.push('  let py = I64.bit_and(y, I64.literal(3))');
  L.push('  let e = idiv(iadd(imul(I4, I64.literal(2)), iadd(imul(I64.literal(2), bayer(px, py)), I64.literal(1))), I64.literal(32))');
  L.push('  if I64.less_than(I64.literal(31), e):');
  L.push('    set e = I64.literal(31)');
  L.push('  end if');
  L.push('  return iadd(imul(e, I64.literal(3)), hue)');
  L.push('end function');
  L.push('');
  return L.join('\n') + '\n';
}

// ---- build_image + seed selection ----
function emitBuild() {
  const L = [];
  L.push('/// Builds the W*H*4 BGRA8 payload for a seed by concatenating the');
  L.push('/// palette slice of every pixel. `bytes.concat` grows geometrically.');
  L.push('/// The order is row-major (y outer, x inner) to match the renderer.');
  L.push('function build_image(seed: I64, pal: Bytes) returns Bytes:');
  L.push('  let pixels = sico.text.encode("")');
  L.push('  let y = I64.literal(0)');
  L.push('  while I64.less_than(y, IMG_H()):');
  L.push('    let x = I64.literal(0)');
  L.push('    while I64.less_than(x, IMG_W()):');
  L.push('      let p = palette_index(x, y, seed)');
  L.push('      let idx = sico.u64.from_i64(imul(p, I64.literal(4)))');
  L.push('      match sico.bytes.slice(pal, idx, U64.literal(4)):');
  L.push('        case ok(px):');
  L.push('          set pixels = sico.bytes.concat(pixels, px)');
  L.push('        case error(_):');
  L.push('      end match');
  L.push('      set x = istep(x)');
  L.push('    end while');
  L.push('    set y = istep(y)');
  L.push('  end while');
  L.push('  return pixels');
  L.push('end function');
  L.push('');
  L.push('/// The seed from the launch arguments: absent -> 7, "alt" -> 42,');
  L.push('/// "headless" -> 7 (no window), anything else -> 7.');
  L.push('function seed_from_arguments(input: ScriptInput) returns I64:');
  L.push('  if U64.equal(sico.list.length(input.arguments), U64.literal(0)):');
  L.push('    return I64.literal(7)');
  L.push('  end if');
  L.push('  match sico.list.get(input.arguments, U64.literal(0)):');
  L.push('    case ok(arg):');
  L.push('      if I64.equal(sico.text.compare(arg, "alt"), I64.literal(0)):');
  L.push('        return I64.literal(42)');
  L.push('      end if');
  L.push('      return I64.literal(7)');
  L.push('    case error(_):');
  L.push('      return I64.literal(7)');
  L.push('  end match');
  L.push('end function');
  L.push('');
  L.push('/// True when the first launch argument is "headless" (1 == true).');
  L.push('function is_headless(input: ScriptInput) returns I64:');
  L.push('  if U64.equal(sico.list.length(input.arguments), U64.literal(0)):');
  L.push('    return I64.literal(0)');
  L.push('  end if');
  L.push('  match sico.list.get(input.arguments, U64.literal(0)):');
  L.push('    case ok(arg):');
  L.push('      if I64.equal(sico.text.compare(arg, "headless"), I64.literal(0)):');
  L.push('        return I64.literal(1)');
  L.push('      end if');
  L.push('      return I64.literal(0)');
  L.push('    case error(_):');
  L.push('      return I64.literal(0)');
  L.push('  end match');
  L.push('end function');
  L.push('');
  return L.join('\n') + '\n';
}

// ---- UI helpers (mirrors examples/desktop/ui-gallery.sico) ----
function emitUiHelpers() {
  const L = [];
  L.push('/// The dropdown labels; index 0/1/2 maps to seed 5/22/39.');
  L.push('function PALETTE_NAMES() returns List[Text]:');
  L.push('  return sico.text.split_words("Galaxy A|Galaxy B|Galaxy C")');
  L.push('end function');
  L.push('');
  L.push('function seed_status(seed: I64) returns Text:');
  L.push('  return sico.text.concat("Spiral galaxy, seed ", sico.i64.to_text(seed))');
  L.push('end function');
  L.push('');
  L.push('/// Dropdown index -> seed. 0/1/2 map to 5/22/39 (distinct twists).');
  L.push('function seed_for_index(index: U64) returns I64:');
  L.push('  if U64.equal(index, U64.literal(0)):');
  L.push('    return I64.literal(5)');
  L.push('  end if');
  L.push('  if U64.equal(index, U64.literal(1)):');
  L.push('    return I64.literal(22)');
  L.push('  end if');
  L.push('  if U64.equal(index, U64.literal(2)):');
  L.push('    return I64.literal(39)');
  L.push('  end if');
  L.push('  return I64.literal(5)');
  L.push('end function');
  L.push('');
  L.push('function present() returns Text:');
  L.push('  match sico.ui.run():');
  L.push('    case ok(_):');
  L.push('      return ""');
  L.push('    case error(name):');
  L.push('      return name');
  L.push('  end match');
  L.push('end function');
  L.push('');
  L.push('/// A typed failure surfaces as an ok script-output with a non-zero exit');
  L.push('/// code, never as a guest error result (pilot convention).');
  L.push('function fail(message: Text) returns Result[ScriptOutput, ScriptError]:');
  L.push('  return ok(ScriptOutput(stdout: sico.text.encode(message), stderr: sico.text.encode(""), exit_code: I64.literal(1)))');
  L.push('end function');
  L.push('');
  return L.join('\n') + '\n';
}

// ---- main ----
function emitMain(w, h) {
  const L = [];
  L.push('function main(input: ScriptInput) returns Result[ScriptOutput, ScriptError]:');
  L.push('  let seed = seed_from_arguments(input)');
  L.push('  let pal = build_palette()');
  L.push('  let pixels = build_image(seed, pal)');
  L.push('');
  L.push('  // Headless mode: build the bitmap, report the byte count and exit');
  L.push('  // without a window (used to measure fuel and verify dimensions).');
  L.push('  if I64.equal(is_headless(input), I64.literal(1)):');
  L.push('    let expected = sico.u64.from_i64(imul(imul(IMG_W(), IMG_H()), I64.literal(4)))');
  L.push('    let got = sico.bytes.length(pixels)');
  L.push('    let report = "pixels="');
  L.push('    set report = sico.text.concat(report, sico.u64.to_text(got))');
  L.push('    if U64.equal(got, expected):');
  L.push('      set report = sico.text.concat(report, " expected=")');
  L.push('      set report = sico.text.concat(report, sico.u64.to_text(expected))');
  L.push('      set report = sico.text.concat(report, " OK")');
  L.push('    else:');
  L.push('      set report = sico.text.concat(report, " MISMATCH expected=")');
  L.push('      set report = sico.text.concat(report, sico.u64.to_text(expected))');
  L.push('    end if');
  L.push('    return ok(ScriptOutput(stdout: sico.text.encode(report), stderr: sico.text.encode(""), exit_code: I64.literal(0)))');
  L.push('  end if');
  L.push('');
  L.push('  match sico.ui.window("Sico Prism Galaxy", I64.literal(880), I64.literal(560)):');
  L.push('    case ok(window):');
  L.push('      match sico.ui.column(window):');
  L.push('        case ok(column):');
  L.push('          match sico.ui.text(column, "Sico Prism Galaxy"):');
  L.push('            case ok(title_h):');
  L.push('              match sico.ui.text(column, seed_status(seed)):');
  L.push('                case ok(sub_h):');
  L.push('                  match sico.ui.image_preview(column, sico.u64.from_i64(IMG_W()), sico.u64.from_i64(IMG_H())):');
  L.push('                    case ok(preview):');
  L.push('                      match sico.ui.progress(column):');
  L.push('                        case ok(progress):');
  L.push('                          match sico.ui.dropdown(column, PALETTE_NAMES()):');
  L.push('                            case ok(dropdown):');
  L.push('                              match sico.ui.row(column):');
  L.push('                                case ok(buttons):');
  L.push('                                  match sico.ui.button(buttons, "Regenerate"):');
  L.push('                                    case ok(regenerate):');
  L.push('                                      match sico.ui.button(buttons, "Exit"):');
  L.push('                                        case ok(exit):');
  L.push('                                          match sico.ui.set_progress(progress, U64.literal(3), U64.literal(10)):');
  L.push('                                            case ok(_):');
  L.push('                                              match sico.ui.draw_image(preview, sico.u64.from_i64(IMG_W()), sico.u64.from_i64(IMG_H()), pixels):');
  L.push('                                                case ok(_):');
  L.push('                                                  let stop = present()');
  L.push('                                                  while U64.equal(sico.text.length(stop), U64.literal(0)):');
  L.push('                                                    match sico.ui.poll_event():');
  L.push('                                                      case some(event):');
  L.push('                                                        match event:');
  L.push('                                                          case ui_event.click(id):');
  L.push('                                                            if U64.equal(id, regenerate):');
  L.push('                                                              set seed = istep(seed)');
  L.push('                                                              set pixels = build_image(seed, pal)');
  L.push('                                                              match sico.ui.draw_image(preview, sico.u64.from_i64(IMG_W()), sico.u64.from_i64(IMG_H()), pixels):');
  L.push('                                                                case ok(_):');
  L.push('                                                                case error(_):');
  L.push('                                                              end match');
  L.push('                                                              match sico.ui.set_progress(progress, U64.literal(6), U64.literal(10)):');
  L.push('                                                                case ok(_):');
  L.push('                                                                case error(_):');
  L.push('                                                              end match');
  L.push('                                                              match sico.ui.set_text(sub_h, seed_status(seed)):');
  L.push('                                                                case ok(_):');
  L.push('                                                                case error(_):');
  L.push('                                                              end match');
  L.push('                                                            end if');
  L.push('                                                            if U64.equal(id, exit):');
  L.push('                                                              set stop = "exit"');
  L.push('                                                            end if');
  L.push('                                                          case ui_event.select(handle, index):');
  L.push('                                                            if U64.equal(handle, dropdown):');
  L.push('                                                              set seed = seed_for_index(index)');
  L.push('                                                              set pixels = build_image(seed, pal)');
  L.push('                                                              match sico.ui.draw_image(preview, sico.u64.from_i64(IMG_W()), sico.u64.from_i64(IMG_H()), pixels):');
  L.push('                                                                case ok(_):');
  L.push('                                                                case error(_):');
  L.push('                                                              end match');
  L.push('                                                              match sico.ui.set_progress(progress, U64.literal(9), U64.literal(10)):');
  L.push('                                                                case ok(_):');
  L.push('                                                                case error(_):');
  L.push('                                                              end match');
  L.push('                                                              match sico.ui.set_text(sub_h, seed_status(seed)):');
  L.push('                                                                case ok(_):');
  L.push('                                                                case error(_):');
  L.push('                                                              end match');
  L.push('                                                            end if');
  L.push('                                                          case ui_event.closed:');
  L.push('                                                            set stop = "closed"');
  L.push('                                                        end match');
  L.push('                                                        if U64.equal(sico.text.length(stop), U64.literal(0)):');
  L.push('                                                          set stop = present()');
  L.push('                                                        end if');
  L.push('                                                      case none:');
  L.push('                                                    end match');
  L.push('                                                  end while');
  L.push('                                                  let msg = sico.text.concat("galaxy seed ", sico.text.concat(sico.i64.to_text(seed), sico.text.concat(" exited: ", stop)))');
  L.push('                                                  return ok(ScriptOutput(stdout: sico.text.encode(msg), stderr: sico.text.encode(""), exit_code: I64.literal(0)))');
  L.push('                                                case error(name):');
  L.push('                                                  return fail(sico.text.concat("draw_image: ", name))');
  L.push('                                              end match');
  L.push('                                            case error(name):');
  L.push('                                              return fail(sico.text.concat("set_progress: ", name))');
  L.push('                                          end match');
  L.push('                                        case error(name):');
  L.push('                                          return fail(sico.text.concat("button Exit: ", name))');
  L.push('                                      end match');
  L.push('                                    case error(name):');
  L.push('                                      return fail(sico.text.concat("button Regenerate: ", name))');
  L.push('                                  end match');
  L.push('                                case error(name):');
  L.push('                                  return fail(sico.text.concat("row: ", name))');
  L.push('                              end match');
  L.push('                            case error(name):');
  L.push('                              return fail(sico.text.concat("dropdown: ", name))');
  L.push('                          end match');
  L.push('                        case error(name):');
  L.push('                          return fail(sico.text.concat("progress: ", name))');
  L.push('                      end match');
  L.push('                    case error(name):');
  L.push('                      return fail(sico.text.concat("image_preview: ", name))');
  L.push('                  end match');
  L.push('                case error(name):');
  L.push('                  return fail(sico.text.concat("text sub: ", name))');
  L.push('              end match');
  L.push('            case error(name):');
  L.push('              return fail(sico.text.concat("text title: ", name))');
  L.push('          end match');
  L.push('        case error(name):');
  L.push('          return fail(sico.text.concat("column: ", name))');
  L.push('      end match');
  L.push('    case error(name):');
  L.push('      return fail(sico.text.concat("window: ", name))');
  L.push('  end match');
  L.push('end function');
  L.push('');
  return L.join('\n') + '\n';
}

// ---- self-check: replicate the emitted pixel model in JS and assert ----
function isqrtJS(n) {
  let lo = 0, hi = 512;
  while (lo < hi) {
    const mid = Math.floor((lo + hi + 1) / 2);
    if (n < mid * mid) hi = mid - 1; else lo = mid;
  }
  return lo;
}
function atan2JS(dx, dy) {
  if (dx === 0) { if (dy < 0) return 49152; if (dy > 0) return 16384; return 0; }
  let oct = 0, x = dx, y = dy;
  if (y < 0) { y = -y; oct = 4; }
  if (x < 0) { x = -x; oct += 2; }
  if (x < y) { const t = x; x = y; y = t; oct += 1; }
  if (x === 0) return oct * 8192;
  const frac = Math.floor(3 * y * x * 8192 / (2 * x * x + y * y));
  switch (oct) {
    case 0: return frac;
    case 1: return 16384 - frac;
    case 2: return 32768 - frac;
    case 3: return 16384 + frac;
    case 4: return 65536 - frac;
    case 5: return 49152 + frac;
    case 6: return 32768 + frac;
    default: return 49152 - frac;
  }
}
const BAYER = [
  [0, 8, 2, 10],
  [12, 4, 14, 6],
  [3, 11, 1, 9],
  [15, 7, 13, 5],
];
function paletteIndexJS(x, y, seed, w, h) {
  const cx = Math.floor(w / 2), cy = Math.floor(h / 2);
  const dx = x - cx, dy = y - cy;
  const r2 = dx * dx + dy * dy;
  const r = isqrtJS(r2);
  const turn = atan2JS(dx, dy);
  const h0 = BigInt(x) * 73856093n ^ BigInt(y) * 83492791n ^ BigInt(seed) * 19349663n;
  const h1 = h0 ^ (h0 >> 13n);
  const h2 = h1 ^ (h1 >> 17n);
  const h3 = h2 * 40535n;
  const core4 = Math.floor(148800 / (300 + r2));
  const twist = 600 + (seed & 63);
  const phase = 2 * turn - r * twist;
  const frac = ((phase % 65536) + 65536) % 65536;
  const d = frac > 32768 ? 65536 - frac : frac;
  let arm4 = 0;
  if (d < 17408) { const wt = 17408 - d; arm4 = Math.floor(wt * wt * 416 / 303038464); }
  let star = 0;
  if ((h3 & 4095n) > 4080n) { if (arm4 === 0 && core4 < 17) star = 1; }
  if (star) { if (((h3 >> 12n) & 255n) < 32n) return { idx: 97, arm4, core4 }; return { idx: 96, arm4, core4 }; }
  let hue = 1;
  if (core4 > 400) hue = 2; else if (arm4 > 0) hue = 0;
  let I4 = core4; if (I4 < arm4) I4 = arm4;
  let e = Math.floor((I4 * 2 + 2 * BAYER[y & 3][x & 3] + 1) / 32);
  if (e > 31) e = 31;
  return { idx: e * 3 + hue, arm4, core4 };
}
function selfcheck(opts) {
  if (colors.length !== LEVELS_PER_HUE * 3 + 2) {
    throw new Error(`palette length ${colors.length} != ${LEVELS_PER_HUE * 3 + 2}`);
  }
  if (LEVELS_PER_HUE !== 32) throw new Error('LEVELS_PER_HUE != 32');
  console.log(`palette entries: ${colors.length} (${LEVELS_PER_HUE} levels x 3 hues + 2 stars)`);

  // distinct palette colors and per-channel reachable check
  const distinct = new Set(colors.map((c) => c.join(',')));
  console.log(`distinct palette colors: ${distinct.size} / ${colors.length}`);

  for (const seed of [7, 42]) {
    const grid = [];
    let stars = 0;
    for (let y = 0; y < opts.h; y++) {
      const row = [];
      for (let x = 0; x < opts.w; x++) {
        const p = paletteIndexJS(x, y, seed, opts.w, opts.h);
        row.push(p);
        if (p.idx === 96 || p.idx === 97) stars++;
      }
      grid.push(row);
    }
    const density = 100 * stars / (opts.w * opts.h);
    console.log(`seed ${seed}: stars=${stars}/${opts.w * opts.h} = ${density.toFixed(3)}%`);
    if (density > 0.4) throw new Error(`seed ${seed}: star density ${density.toFixed(3)}% > 0.4%`);

    // horizontal luma gradient in arm pixels (arm4 > 0), stars excluded.
    // Arm pixels have hue 0, so the luminance level is e = idx/3. Measure the
    // fraction whose horizontal level step is <= 2 levels (owner criterion).
    let armPix = 0, okDelta = 0;
    const hist = {};
    for (let y = 0; y < opts.h; y++) {
      for (let x = 0; x < opts.w - 1; x++) {
        const a = grid[y][x], b = grid[y][x + 1];
        if (a.arm4 > 0 && b.arm4 > 0 && a.idx < 96 && b.idx < 96) {
          armPix++;
          const ea = Math.floor(a.idx / 3), eb = Math.floor(b.idx / 3);
          const dd = Math.abs(ea - eb);
          hist[dd] = (hist[dd] || 0) + 1;
          if (dd <= 2) okDelta++;
        }
      }
    }
    const pct = 100 * okDelta / armPix;
    const hstr = Object.keys(hist).sort((p, q) => p - q).map((k) => `${k}:${hist[k]}`).join(' ');
    console.log(`seed ${seed}: arm adjacents=${armPix}, level step<=2 = ${pct.toFixed(2)}%  (hist ${hstr})`);
    if (pct < 95) throw new Error(`seed ${seed}: gradient ${pct.toFixed(2)}% < 95%`);
  }
  console.log('selfcheck OK');
}

function main() {
  const args = process.argv.slice(2);
  const opts = { w: 480, h: 300, out: null };
  for (let i = 0; i < args.length; i++) {
    if (args[i] === '--w') opts.w = parseInt(args[++i], 10);
    else if (args[i] === '--h') opts.h = parseInt(args[++i], 10);
    else if (args[i] === '--out') opts.out = args[++i];
  }

  if (args.includes('--selfcheck')) { selfcheck(opts); return; }

  const out = [];
  out.push(`/// Sico Prism galaxy demo: a deterministic spiral galaxy bitmap shown`);
  out.push(`/// in a real sico:script/ui@1 window. Generated by tools/gen_galaxy.js`);
  out.push(`/// (do not edit the palette/byte sections by hand).`);
  out.push(`///`);
  out.push(`/// v0 constraints: no infix arithmetic/bitwise operators and no u8`);
  out.push(`/// literal; all math goes through checked intrinsics and every byte is`);
  out.push(`/// the k-th byte of a UTF-8 scalar literal (palette quantized to the`);
  out.push(`/// reachable level set). The image uses 32 luminance levels per hue`);
  out.push(`/// with 4x4 ordered dithering (bayer) to break up banding, a`);
  out.push(`/// continuous rational core and quadratic spiral-arm profile, and a`);
  out.push(`/// sparse star field (~0.37%) placed only outside the arm/core.`);
  out.push(`record ScriptInput:`);
  out.push(`  field arguments: List[Text]`);
  out.push(`  field stdin: Bytes`);
  out.push(`end record`);
  out.push(`record ScriptOutput:`);
  out.push(`  field stdout: Bytes`);
  out.push(`  field stderr: Bytes`);
  out.push(`  field exit_code: I64`);
  out.push(`end record`);
  out.push(`enum ScriptErrorCode:`);
  out.push(`  case InvalidInput`);
  out.push(`  case ResourceLimit`);
  out.push(`  case DomainError`);
  out.push(`  case Cancelled`);
  out.push(`end enum`);
  out.push(`record ScriptError:`);
  out.push(`  field code: ScriptErrorCode`);
  out.push(`  field message: Text`);
  out.push(`end record`);
  out.push('');
  out.push(`/// RFC-0056 D5: the host-surface event enum, pinned shape.`);
  out.push(`enum ui_event:`);
  out.push(`  case click(id: U64)`);
  out.push(`  case select(handle: U64, index: U64)`);
  out.push(`  case closed`);
  out.push(`end enum`);
  out.push('');
  out.push(emitPalette());
  out.push(emitArith());
  out.push(emitGeometry(opts.w, opts.h));
  out.push(emitMath());
  out.push(emitBayer());
  out.push(emitPixelIndex());
  out.push(emitBuild());
  out.push(emitUiHelpers());
  out.push(emitMain(opts.w, opts.h));

  const target = opts.out || path.join(__dirname, '..', 'apps', 'galaxy', 'galaxy.sico');
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, out.join('\n'), 'utf8');
  console.log('wrote', target, `(${opts.w}x${opts.h}, seed default 7 alt 42)`);
}

main();
