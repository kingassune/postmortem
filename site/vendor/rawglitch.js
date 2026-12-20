// POSTMORTEM "Raw + glitch" token art: integer-only reference.
//
// This file is the specification for src/Renderer.sol. Every value is a whole number and every
// operation exists in Solidity (32-bit wrapping arithmetic, truncating division), so the
// contract must return byte-for-byte the same SVG as render() here for every incident and edition.
//
//   render({txHash: "64 hex chars", year: 2016, chainId: 1}, edition 0..7) -> SVG string
//
// The drawing is a field of slabs split by a fracture. The fracture comes from the first
// five bytes of the transaction hash, so all eight editions of an incident share it.
// The edition picks one of eight readings of the same plan.
(function (root) {
  "use strict";
  var READINGS = ["INTEGRITY", "ANOMALY", "FRACTURE", "ABSENCE", "RESIDUE", "ECHO", "RECONSTRUCTION", "MEMORY"];
  // ground, ink, mid, accent, light (etched lines), line (outlines and hand marks)
  var PALETTES = [
    ["#e9dfc6", "#141414", "#1f52c4", "#e2301f", "#f5c518", "#141414"],
    ["#121212", "#efe6d2", "#d92b1e", "#f5c518", "#121212", "#efe6d2"],
    ["#f0b712", "#141414", "#c9361f", "#157f7a", "#fbf2dc", "#141414"],
    ["#3d86c6", "#141414", "#efe6d2", "#e2301f", "#f5c518", "#141414"]
  ];
  var GAP = [4, 17, 61, 142, 35, 25, 12, 29];
  var RETENTION = [100, 94, 100, 93, 53, 84, 94, 77];

  function tdiv(a, b) { return (a / b) | 0; }            // truncating division, as in Solidity
  function fdiv(a, b) { return Math.floor(a / b); }       // floor division (b > 0)
  function byteAt(hex, i) { return parseInt(hex.substr(i * 2, 2), 16); }

  function render(inc, edition) {
    var hex = inc.txHash.toLowerCase().replace(/^0x/, "");
    var k, i, side;

    // ---- random stream: FNV-style fold of the hash, then mulberry32 ----
    var s = 0x811c9dc5;
    for (k = 0; k < 8; k++) s = Math.imul(s ^ parseInt(hex.substr(k * 8, 8), 16), 0x01000193) >>> 0;
    function next() {
      s = (s + 0x6D2B79F5) >>> 0;
      var t = Math.imul(s ^ (s >>> 15), 1 | s) >>> 0;
      t = ((t + Math.imul(t ^ (t >>> 7), 61 | t)) >>> 0 ^ t) >>> 0;
      return (t ^ (t >>> 14)) >>> 0;
    }
    function R(n) { return Math.floor(next() * n / 4294967296); } // uniform 0..n-1

    // ---- fracture, from hash bytes 0..4 (same rule as the first renderer) ----
    var b0 = byteAt(hex, 0), stepped = (b0 & 4) !== 0, axis = (b0 & 3) * 90, fa, fb;
    if (stepped) {
      fa = 3 + byteAt(hex, 1) % 11; fb = 3 + byteAt(hex, 2) % 11;
      if (fa === fb) fb = fa > 8 ? fa - 3 : fa + 3;
    } else {
      fa = 150 + tdiv(byteAt(hex, 1) * 500, 255); fb = 150 + tdiv(byteAt(hex, 2) * 500, 255);
    }
    function fault(y) {
      if (stepped) { var st = fdiv(y - 100, 200); if (st < 0) st = 0; if (st > 3) st = 3; return 100 + 50 * (fa + tdiv((fb - fa) * st, 3)); }
      var d = y - 100; if (d < 0) d = 0; if (d > 800) d = 800;
      return 100 + fa + tdiv((fb - fa) * d, 800);
    }

    // ---- plan ----
    var pal = PALETTES[R(4)], mode = R(4), phase = R(1024), stride = 6 + R(4);
    // sine of an angle given in 1/1024 turns, times 1000 (Bhaskara approximation)
    function sin1000(a) {
      a = ((a % 1024) + 1024) % 1024;
      var neg = a >= 512; if (neg) a -= 512;
      var p = a * (512 - a), v = tdiv(4000 * p, 327680 - p);
      return neg ? -v : v;
    }
    function edge(y, sd) {
      var t = tdiv((y - 500) * 5, 2), at = t < 0 ? -t : t, u;       // t = (y-500)/400, times 1000
      if (sd < 0) {
        if (mode === 0) return 150 + tdiv(at * 82, 1000);
        if (mode === 1) return 150 + tdiv(sin1000(tdiv(t * 326, 1000) + phase) * 58, 1000);
        if (mode === 2) return 150 + fdiv(t * 3 + 500, 1000) * 24;
        return 150 + tdiv(at * 120, 1000);
      }
      if (mode === 0) { u = t + 250; if (u < 0) u = -u; return 850 - tdiv(u * 74, 1000); }
      if (mode === 1) return 850 - tdiv(sin1000(tdiv(t * 326, 1000) + phase + 256) * 64, 1000);
      if (mode === 2) return 850 - fdiv(-t * 3 + 500, 1000) * 22;
      u = t - 250; if (u < 0) u = -u; return 850 - tdiv(u * 100, 1000);
    }
    var widths = [], total = 0;
    for (i = 0; i < stride; i++) { widths[i] = 580 + R(1300); total += widths[i]; }

    var gap = GAP[edition], residue = edition === 4, out = "";
    var y = 115;
    for (i = 0; i < stride; i++) {
      var h = tdiv(770 * widths[i], total), top = y + 2, bottom = y + h - 3; y += h;
      for (side = -1; side <= 1; side += 2) {
        var outer1 = edge(top, side) + side * (R(70) - 35), outer2 = edge(bottom, side) + side * (R(60) - 30);
        var shift = 8 + R(22), edgeR = 2 + R(10), tone = R(100), retain = R(100), nm = 7 + R(8), marks = [];
        for (k = 0; k < nm; k++) marks.push([R(840), R(1000), R(1000), R(3)]);
        if (retain >= RETENTION[edition]) continue;
        var extra = edition === 2 ? shift : edition === 1 ? tdiv(shift * 3, 10) : 0;
        var inner1 = fault(top) + side * (gap + extra + edgeR), inner2 = fault(bottom) + side * (gap + extra + tdiv(edgeR * 6, 10));
        // a slab narrower than 10 on either edge is left out (on side -1 the outer edge is the left one)
        if (side * (outer1 - inner1) < 10 || side * (outer2 - inner2) < 10) continue;
        var dy = edition === 1 ? tdiv((retain - 50) * 24, 100) : edition === 2 ? side * 9 : 0;
        var dx = edition === 2 ? side * tdiv(shift * 4, 10) : 0;
        var oA = outer1 + dx, oB = outer2 + dx, iA = inner1 + dx, iB = inner2 + dx, T = top + dy, B = bottom + dy;
        if (edition === 5 || edition === 7) { // displaced echo behind the slab
          var ex = side * 19;
          out += '<path class="e" d="M' + (oA + ex) + " " + (T + 14) + " " + (iA + ex) + " " + (T + 14) + " " + (iB + ex) + " " + (B + 14) + " " + (oB + ex) + " " + (B + 14) + 'Z"/>';
        }
        if (!residue) { // two extruded faces; the sides of the fracture extrude in opposite directions
          var o = -side * 16, face = function (x1, y1, x2, y2) {
            return "M" + x1 + " " + y1 + " " + x2 + " " + y2 + " " + (x2 + o) + " " + (y2 - o) + " " + (x1 + o) + " " + (y1 - o) + "Z";
          };
          out += '<path class="s" d="' + face(iA, T, iB, B) + (side < 0 ? face(oA, T, iA, T) : face(iB, B, oB, B)) + '"/>';
        }
        out += '<path class="' + (tone < 13 ? "c" : tone < 54 ? "k" : "m") + '" d="M' + oA + " " + T + " " + iA + " " + T + " " + iB + " " + B + " " + oB + " " + B + 'Z"/>';
        var lines = ["", "", ""];
        for (k = 0; k < nm; k++) {
          var t1 = 80 + marks[k][0], yy = top + tdiv((bottom - top) * t1, 1000) + dy;
          var a = oA + tdiv((oB - oA) * t1, 1000), b = iA + tdiv((iB - iA) * t1, 1000);
          var lo = (a < b ? a : b) + 5, hi = (a < b ? b : a) - 5, w = hi - lo;
          if (w < 4) continue;
          var x = lo + tdiv(marks[k][1] * w * 8, 10000), end = x + tdiv(marks[k][2] * (hi - x), 1000);
          lines[marks[k][3]] += "M" + x + " " + yy + "H" + end;
        }
        for (k = 0; k < 3; k++) if (lines[k]) out += '<path class="l' + k + '" d="' + lines[k] + '"/>';
        if (i % 2 === 0) {
          var ma = tdiv(oA + oB, 2), mb = tdiv(iA + iB, 2);
          out += '<path class="t" d="M' + (ma + tdiv((mb - ma) * 12, 100)) + " " + (tdiv(top + bottom, 2) + dy - 12) + 'v24"/>';
        }
      }
    }
    // fracture line
    var fp;
    if (stepped) fp = "M" + fault(100) + " 100V300H" + fault(300) + "V500H" + fault(500) + "V700H" + fault(700) + "V900";
    else fp = "M" + fault(100) + " 100L" + fault(900) + " 900";
    out += '<path class="f" d="' + fp + '"/>';
    if (edition === 6) { // bridges across the fracture
      var br = "";
      for (i = 0; i < 4; i++) br += "M" + (fault(200 + i * 205) - 34) + " " + (200 + i * 205) + "h68";
      out += '<path class="b" d="' + br + '"/>';
    }

    // ---- hand marks, placed from hash bytes 8..16 ----
    var B8 = function (n) { return byteAt(hex, n); };
    var tx = 70 + B8(8) % 560, ty = 70 + B8(9) % 40, n = 3 + B8(10) % 5, td = "";
    for (i = 0; i < n; i++) td += "M" + (tx + i * 13) + " " + ty + "v" + (34 + B8(11 + i) % 9);
    if (n >= 5) td += "M" + (tx - 8) + " " + (ty + 30) + "l" + (n * 13 + 6) + "-22";
    var yx = 80 + B8(12) % 620, yy2 = 945 - B8(13) % 30, bx = 820 + B8(15) % 90, by = 80 + B8(16) % 700;
    var hand = '<path class="h" d="' + td + '"/>'
      + '<text class="y" x="' + yx + '" y="' + yy2 + '">' + inc.year + "</text>"
      + '<path class="x" d="M' + (yx - 12) + " " + (yy2 - 18) + "l176-" + (4 + B8(14) % 14) + '"/>'
      + '<path class="q" d="M' + bx + " " + by + "h38v38h-38zl38 38m0-38l-38 38" + '"/>';

    // ---- three displaced slices, from hash bytes 20..31 ----
    var bands = "";
    for (i = 0; i < 3; i++) {
      var sy = 90 + (B8(20 + i) * 3) % 820, sh = 10 + B8(23 + i) % 40, sx = (B8(26 + i) % 2 ? 1 : -1) * (18 + B8(29 + i) % 50);
      bands += '<clipPath id="c' + i + '"><path d="M0 ' + sy + "h1000v" + sh + 'H0z"/></clipPath><g clip-path="url(#c' + i + ')"><path class="g" d="M0 0h1000v1000H0z"/><use href="#a" x="' + sx + '"/></g>';
    }

    var css = "path{fill:none}"
      + ".g{fill:" + pal[0] + "}"
      + (residue
        ? ".k{fill:" + pal[1] + ";opacity:.53}.m{fill:" + pal[2] + ";opacity:.53}.c{fill:" + pal[3] + ";opacity:.53}"
        : ".k,.m,.c,.s{stroke:" + pal[5] + ";stroke-width:5;stroke-linejoin:round}.k{fill:" + pal[1] + "}.m{fill:" + pal[2] + "}.c{fill:" + pal[3] + "}.s{fill:" + pal[3] + ";stroke-width:3}")
      + ".e{fill:" + pal[3] + ";opacity:.32}"
      + ".l0,.l1,.l2{stroke:" + pal[4] + ";opacity:" + (residue ? ".42" : ".9") + "}.l0{stroke-width:.8}.l1{stroke-width:1.4}.l2{stroke-width:2}"
      + ".t{stroke:" + pal[3] + ";stroke-width:2;opacity:.75}"
      + ".f{stroke:" + pal[3] + ";stroke-width:" + (edition === 2 ? 8 : edition === 3 ? 5 : 6) + "}"
      + ".b{stroke:" + pal[3] + ";stroke-width:6}"
      + ".h{stroke:" + pal[5] + ";stroke-width:4;stroke-linecap:round}"
      + ".x{stroke:" + pal[3] + ";stroke-width:7;stroke-linecap:round}"
      + ".q{stroke:" + pal[3] + ";stroke-width:4}"
      + "text{font-family:monospace}.y{font-size:64px;font-weight:700;fill:" + pal[5] + "}.n{font-size:15px;fill:#efe6d2}";

    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1090"><style>' + css + "</style>"
      + '<filter id="x"><feColorMatrix values="1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0"/><feOffset dx="-6" result="r"/><feColorMatrix in="SourceGraphic" values="0 0 0 0 0 0 1 0 0 0 0 0 1 0 0 0 0 0 1 0"/><feOffset dx="6"/><feBlend in2="r" mode="screen"/></filter>'
      + '<filter id="w"><feTurbulence baseFrequency=".035" numOctaves="2" seed="' + (b0 + 1) + '"/><feDisplacementMap in="SourceGraphic" scale="9"><animate attributeName="scale" values="9;9;9;9;30;9;9;14;9" dur="7s" repeatCount="indefinite" calcMode="discrete"/></feDisplacementMap></filter>'
      + '<g filter="url(#x)"><path class="g" d="M0 0h1000v1000H0z"/><g id="a" filter="url(#w)"><g transform="rotate(' + axis + ' 500 500)">' + out + "</g>" + hand + "</g>" + bands + "</g>"
      + '<path d="M0 1000h1000v90H0z" style="fill:#121212"/>'
      + '<text class="n" x="48" y="1034">' + READINGS[edition] + " " + (edition + 1) + "/8</text>"
      + '<text class="n" x="48" y="1062">' + (inc.chainId === 0 ? "" : "0x") + hex + "</text></svg>";
  }

  var api = { render: render, READINGS: READINGS };
  if (typeof module !== "undefined" && module.exports) module.exports = api; else root.RawGlitch = api;
})(typeof self !== "undefined" ? self : this);
