// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Incident, IRenderer} from "../Types.sol";

/// @title RendererV2
/// @notice LEGACY. The "Raw + glitch" artwork of art/reference/rawglitch.js, kept for the record; nothing deploys it.
/// The live renderer is src/Renderer.sol. Unchanged apart from the name and the import path.
///
/// @notice Pure SVG generator for the "Raw + glitch" artwork. Same incident and edition always
/// give the same bytes. No storage, no owner, no external calls.
///
/// This contract is a port of `art/reference/rawglitch.js`, which is the specification. It must
/// return byte-for-byte what the reference returns; `test_artMatchesReference_all2048` checks
/// that for every token id. Read the reference alongside this file: names follow it.
///
/// The drawing is a field of slabs split by a fracture. Only `txHash`, `year` and `chainId` are
/// used. The fracture comes from hash bytes 0..2, so the eight editions of an incident share it;
/// the edition picks one of eight readings of the same plan.
///
/// Arithmetic: geometry is int256 (Solidity division truncates toward zero, as the reference's
/// `tdiv` does); the random stream is 32-bit and wraps, so it is masked by hand.
contract RendererV2 is IRenderer {
    uint256 private constant EDITIONS = 8;
    /// @dev Output buffer. No input can produce more: 18 slabs of at most about 610 bytes plus
    /// under 3,500 fixed bytes. The largest real token is far below this (see docs/TEST_REPORT.md).
    uint256 private constant CAP = 20_000;
    uint256 private constant M32 = 0xffffffff;

    /// @dev ground, ink, mid, accent, light, line: 6 colours of 7 bytes for each of 4 palettes.
    bytes private constant PALETTES = "#e9dfc6#141414#1f52c4#e2301f#f5c518#141414"
        "#121212#efe6d2#d92b1e#f5c518#121212#efe6d2" "#f0b712#141414#c9361f#157f7a#fbf2dc#141414"
        "#3d86c6#141414#efe6d2#e2301f#f5c518#141414";

    struct Ctx {
        uint256 p; // write pointer into the output buffer
        uint256 s; // random stream state, 32 bits
        uint256 pal; // memory address of the chosen palette (42 bytes)
        bytes32 h;
        uint256 edition;
        uint256 mode; // edge profile, 0..3
        int256 phase;
        bool stepped; // fracture is a staircase, else a straight line
        int256 fa; // fracture start
        int256 fb; // fracture end
        int256 gap;
        int256 retention;
    }

    /// @dev Scratch space for one slab, allocated once and reused.
    struct Slab {
        int256 side; // -1 left of the fracture, +1 right
        int256 top;
        int256 bottom;
        int256 dy;
        int256 oA; // outer edge at the top
        int256 oB; // outer edge at the bottom
        int256 iA; // inner (fracture) edge at the top
        int256 iB;
        uint256 tone;
        uint256 nm; // number of etched marks, 7..14
        int256[14] m0; // raw marks, then (x, y, end) once placed
        int256[14] m1;
        int256[14] m2;
        uint256[14] m3; // line weight 0..2; 3 = dropped
    }

    function render(Incident calldata inc, uint8 edition) external pure returns (string memory) {
        require(edition < EDITIONS, "edition");
        bytes memory buf = new bytes(CAP);
        bytes memory palettes = PALETTES;
        Ctx memory c;
        uint256 start;
        assembly {
            start := add(buf, 32)
        }
        c.p = start;
        c.h = inc.txHash;
        c.edition = edition;
        c.gap = int256(uint256([4, 17, 61, 142, 35, 25, 12, 29][edition]));
        c.retention = int256(uint256([100, 94, 100, 93, 53, 84, 94, 77][edition]));

        // random stream: FNV-style fold of the hash, then mulberry32
        unchecked {
            uint256 s = 0x811c9dc5;
            for (uint256 k; k < 8; ++k) {
                s = ((s ^ ((uint256(c.h) >> (224 - 32 * k)) & M32)) * 0x01000193) & M32;
            }
            c.s = s;
        }

        // fracture, from hash bytes 0..2
        uint256 b0 = _byte(c, 0);
        c.stepped = (b0 & 4) != 0;
        if (c.stepped) {
            c.fa = int256(3 + _byte(c, 1) % 11);
            c.fb = int256(3 + _byte(c, 2) % 11);
            if (c.fa == c.fb) c.fb = c.fa > 8 ? c.fa - 3 : c.fa + 3;
        } else {
            c.fa = int256(150 + _byte(c, 1) * 500 / 255);
            c.fb = int256(150 + _byte(c, 2) * 500 / 255);
        }

        // plan
        {
            uint256 pal = _r(c, 4);
            assembly {
                pal := add(add(palettes, 32), mul(pal, 42))
            }
            c.pal = pal;
        }
        c.mode = _r(c, 4);
        c.phase = int256(_r(c, 1024));
        uint256 stride = 6 + _r(c, 4);

        _head(c, b0);
        _slabs(c, stride);
        _fractureLine(c);
        _put(c, "</g>");
        _hand(c, inc.year);
        _put(c, "</g>");
        _bands(c);
        _footer(c, inc.chainId);

        uint256 len = c.p - start;
        assert(len <= CAP);
        assembly {
            mstore(buf, len)
        }
        return string(buf);
    }

    function className(uint8 vulnClass) external pure returns (string memory) {
        if (vulnClass == 0) return "Reentrancy";
        if (vulnClass == 1) return "Oracle Manipulation";
        if (vulnClass == 2) return "Access Control";
        if (vulnClass == 3) return "Bridge";
        if (vulnClass == 4) return "Logic Error";
        if (vulnClass == 5) return "Key Compromise";
        if (vulnClass == 6) return "Flash Loan";
        return "Other";
    }

    // ------------------------------------------------------------------ parts

    function _head(Ctx memory c, uint256 b0) private pure {
        bool residue = c.edition == 4;
        _put(c, '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1090"><style>path{fill:none}.g{fill:');
        _col(c, 0);
        if (residue) {
            _put(c, "}.k{fill:");
            _col(c, 1);
            _put(c, ";opacity:.53}.m{fill:");
            _col(c, 2);
            _put(c, ";opacity:.53}.c{fill:");
            _col(c, 3);
            _put(c, ";opacity:.53}");
        } else {
            _put(c, "}.k,.m,.c,.s{stroke:");
            _col(c, 5);
            _put(c, ";stroke-width:5;stroke-linejoin:round}.k{fill:");
            _col(c, 1);
            _put(c, "}.m{fill:");
            _col(c, 2);
            _put(c, "}.c{fill:");
            _col(c, 3);
            _put(c, "}.s{fill:");
            _col(c, 3);
            _put(c, ";stroke-width:3}");
        }
        _put(c, ".e{fill:");
        _col(c, 3);
        _put(c, ";opacity:.32}.l0,.l1,.l2{stroke:");
        _col(c, 4);
        _put(c, residue ? ";opacity:.42" : ";opacity:.9");
        _put(c, "}.l0{stroke-width:.8}.l1{stroke-width:1.4}.l2{stroke-width:2}.t{stroke:");
        _col(c, 3);
        _put(c, ";stroke-width:2;opacity:.75}.f{stroke:");
        _col(c, 3);
        _put(c, ";stroke-width:");
        _num(c, c.edition == 2 ? int256(8) : c.edition == 3 ? int256(5) : int256(6));
        _put(c, "}.b{stroke:");
        _col(c, 3);
        _put(c, ";stroke-width:6}.h{stroke:");
        _col(c, 5);
        _put(c, ";stroke-width:4;stroke-linecap:round}.x{stroke:");
        _col(c, 3);
        _put(c, ";stroke-width:7;stroke-linecap:round}.q{stroke:");
        _col(c, 3);
        _put(c, ";stroke-width:4}text{font-family:monospace}.y{font-size:64px;font-weight:700;fill:");
        _col(c, 5);
        _put(
            c,
            "}.n{font-size:15px;fill:#efe6d2}</style>"
            '<filter id="x"><feColorMatrix values="1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0"/><feOffset dx="-6" result="r"/>'
            '<feColorMatrix in="SourceGraphic" values="0 0 0 0 0 0 1 0 0 0 0 0 1 0 0 0 0 0 1 0"/><feOffset dx="6"/>'
            '<feBlend in2="r" mode="screen"/></filter>'
            '<filter id="w"><feTurbulence baseFrequency=".035" numOctaves="2" seed="'
        );
        _num(c, int256(b0 + 1));
        _put(
            c,
            '"/><feDisplacementMap in="SourceGraphic" scale="9">'
            '<animate attributeName="scale" values="9;9;9;9;30;9;9;14;9" dur="7s" repeatCount="indefinite" calcMode="discrete"/>'
            "</feDisplacementMap></filter>"
            '<g filter="url(#x)"><path class="g" d="M0 0h1000v1000H0z"/><g id="a" filter="url(#w)"><g transform="rotate('
        );
        _num(c, int256((b0 & 3) * 90));
        _put(c, ' 500 500)">');
    }

    function _slabs(Ctx memory c, uint256 stride) private pure {
        int256[9] memory widths;
        int256 total;
        for (uint256 i; i < stride; ++i) {
            widths[i] = int256(580 + _r(c, 1300));
            total += widths[i];
        }
        Slab memory b;
        int256 y = 115;
        for (uint256 i; i < stride; ++i) {
            int256 h = 770 * widths[i] / total;
            b.top = y + 2;
            b.bottom = y + h - 3;
            y += h;
            for (int256 side = -1; side <= 1; side += 2) {
                b.side = side;
                if (_plan(c, b)) _draw(c, b, i % 2 == 0);
            }
        }
    }

    /// @dev Draws every random number the slab uses, in the reference's order, and only then
    /// decides whether the slab is kept. Returns false when it is left out.
    function _plan(Ctx memory c, Slab memory b) private pure returns (bool) {
        int256 side = b.side;
        int256 outer1 = _edge(c, b.top, side) + side * (int256(_r(c, 70)) - 35);
        int256 outer2 = _edge(c, b.bottom, side) + side * (int256(_r(c, 60)) - 30);
        int256 shift = 8 + int256(_r(c, 22));
        int256 edgeR = 2 + int256(_r(c, 10));
        b.tone = _r(c, 100);
        int256 retain = int256(_r(c, 100));
        uint256 nm = 7 + _r(c, 8);
        b.nm = nm;
        for (uint256 k; k < nm; ++k) {
            b.m0[k] = int256(_r(c, 840));
            b.m1[k] = int256(_r(c, 1000));
            b.m2[k] = int256(_r(c, 1000));
            b.m3[k] = _r(c, 3);
        }
        if (retain >= c.retention) return false;

        uint256 e = c.edition;
        int256 inner1 = c.gap + (e == 2 ? shift : e == 1 ? shift * 3 / 10 : int256(0));
        int256 inner2 = _fault(c, b.bottom) + side * (inner1 + edgeR * 6 / 10);
        inner1 = _fault(c, b.top) + side * (inner1 + edgeR);
        // a slab narrower than 10 on either edge is left out
        if (side * (outer1 - inner1) < 10 || side * (outer2 - inner2) < 10) return false;

        b.dy = e == 1 ? (retain - 50) * 24 / 100 : e == 2 ? side * 9 : int256(0);
        int256 dx = e == 2 ? side * (shift * 4 / 10) : int256(0);
        b.oA = outer1 + dx;
        b.oB = outer2 + dx;
        b.iA = inner1 + dx;
        b.iB = inner2 + dx;
        return true;
    }

    function _draw(Ctx memory c, Slab memory b, bool tick) private pure {
        int256 side = b.side;
        int256 t = b.top + b.dy;
        int256 bt = b.bottom + b.dy;
        if (c.edition == 5 || c.edition == 7) {
            // displaced echo behind the slab
            int256 ex = side * 19;
            _put(c, '<path class="e" d="');
            _quad(c, b.oA + ex, t + 14, b.iA + ex, t + 14, b.iB + ex, bt + 14, b.oB + ex, bt + 14);
            _put(c, '"/>');
        }
        if (c.edition != 4) {
            // two extruded faces; the sides of the fracture extrude in opposite directions
            int256 o = -side * 16;
            _put(c, '<path class="s" d="');
            _quad(c, b.iA, t, b.iB, bt, b.iB + o, bt - o, b.iA + o, t - o);
            if (side < 0) _quad(c, b.oA, t, b.iA, t, b.iA + o, t - o, b.oA + o, t - o);
            else _quad(c, b.iB, bt, b.oB, bt, b.oB + o, bt - o, b.iB + o, bt - o);
            _put(c, '"/>');
        }
        _put(c, b.tone < 13 ? '<path class="c" d="' : b.tone < 54 ? '<path class="k" d="' : '<path class="m" d="');
        _quad(c, b.oA, t, b.iA, t, b.iB, bt, b.oB, bt);
        _put(c, '"/>');
        _marks(c, b);
        if (tick) {
            int256 ma = (b.oA + b.oB) / 2;
            int256 mb = (b.iA + b.iB) / 2;
            _put(c, '<path class="t" d="M');
            _num(c, ma + (mb - ma) * 12 / 100);
            _ch(c, " ");
            _num(c, (b.top + b.bottom) / 2 + b.dy - 12);
            _put(c, 'v24"/>');
        }
    }

    /// @dev Etched lines inside a slab, grouped by weight into at most three paths.
    function _marks(Ctx memory c, Slab memory b) private pure {
        uint256 nm = b.nm;
        for (uint256 k; k < nm; ++k) {
            int256 t1 = 80 + b.m0[k];
            int256 lo = b.oA + (b.oB - b.oA) * t1 / 1000;
            int256 hi = b.iA + (b.iB - b.iA) * t1 / 1000;
            if (lo > hi) (lo, hi) = (hi, lo);
            lo += 5;
            hi -= 5;
            if (hi - lo < 4) {
                b.m3[k] = 3;
                continue;
            }
            int256 x = lo + b.m1[k] * (hi - lo) * 8 / 10000;
            b.m2[k] = x + b.m2[k] * (hi - x) / 1000;
            b.m1[k] = b.top + (b.bottom - b.top) * t1 / 1000 + b.dy;
            b.m0[k] = x;
        }
        for (uint256 w; w < 3; ++w) {
            bool open;
            for (uint256 k; k < nm; ++k) {
                if (b.m3[k] != w) continue;
                if (!open) {
                    open = true;
                    _put(c, '<path class="l');
                    _num(c, int256(w));
                    _put(c, '" d="');
                }
                _ch(c, "M");
                _num(c, b.m0[k]);
                _ch(c, " ");
                _num(c, b.m1[k]);
                _ch(c, "H");
                _num(c, b.m2[k]);
            }
            if (open) _put(c, '"/>');
        }
    }

    function _fractureLine(Ctx memory c) private pure {
        _put(c, '<path class="f" d="M');
        _num(c, _fault(c, 100));
        if (c.stepped) {
            _put(c, " 100V300H");
            _num(c, _fault(c, 300));
            _put(c, "V500H");
            _num(c, _fault(c, 500));
            _put(c, "V700H");
            _num(c, _fault(c, 700));
            _put(c, 'V900"/>');
        } else {
            _put(c, " 100L");
            _num(c, _fault(c, 900));
            _put(c, ' 900"/>');
        }
        if (c.edition == 6) {
            // bridges across the fracture
            _put(c, '<path class="b" d="');
            for (int256 i; i < 4; ++i) {
                _ch(c, "M");
                _num(c, _fault(c, 200 + i * 205) - 34);
                _ch(c, " ");
                _num(c, 200 + i * 205);
                _put(c, "h68");
            }
            _put(c, '"/>');
        }
    }

    /// @dev Hand marks, placed from hash bytes 8..16: a tally, the year, a strike under it, a crossed box.
    function _hand(Ctx memory c, uint16 year) private pure {
        int256 hx = int256(70 + _byte(c, 8) % 560);
        int256 ty = int256(70 + _byte(c, 9) % 40);
        uint256 n = 3 + _byte(c, 10) % 5;
        _put(c, '<path class="h" d="');
        for (uint256 i; i < n; ++i) {
            _ch(c, "M");
            _num(c, hx + int256(i) * 13);
            _ch(c, " ");
            _num(c, ty);
            _ch(c, "v");
            _num(c, int256(34 + _byte(c, 11 + i) % 9));
        }
        if (n >= 5) {
            _ch(c, "M");
            _num(c, hx - 8);
            _ch(c, " ");
            _num(c, ty + 30);
            _ch(c, "l");
            _num(c, int256(n * 13 + 6));
            _put(c, "-22");
        }
        int256 yx = int256(80 + _byte(c, 12) % 620);
        int256 yy = 945 - int256(_byte(c, 13) % 30);
        _put(c, '"/><text class="y" x="');
        _num(c, yx);
        _put(c, '" y="');
        _num(c, yy);
        _put(c, '">');
        _num(c, int256(uint256(year)));
        _put(c, '</text><path class="x" d="M');
        _num(c, yx - 12);
        _ch(c, " ");
        _num(c, yy - 18);
        _put(c, "l176-");
        _num(c, int256(4 + _byte(c, 14) % 14));
        _put(c, '"/><path class="q" d="M');
        _num(c, int256(820 + _byte(c, 15) % 90));
        _ch(c, " ");
        _num(c, int256(80 + _byte(c, 16) % 700));
        _put(c, 'h38v38h-38zl38 38m0-38l-38 38"/>');
    }

    /// @dev Three displaced slices of the picture, from hash bytes 20..31.
    function _bands(Ctx memory c) private pure {
        for (uint256 i; i < 3; ++i) {
            int256 sx = int256(18 + _byte(c, 29 + i) % 50);
            if (_byte(c, 26 + i) % 2 == 0) sx = -sx;
            _put(c, '<clipPath id="c');
            _num(c, int256(i));
            _put(c, '"><path d="M0 ');
            _num(c, int256(90 + (_byte(c, 20 + i) * 3) % 820));
            _put(c, "h1000v");
            _num(c, int256(10 + _byte(c, 23 + i) % 40));
            _put(c, 'H0z"/></clipPath><g clip-path="url(#c');
            _num(c, int256(i));
            _put(c, ')"><path class="g" d="M0 0h1000v1000H0z"/><use href="#a" x="');
            _num(c, sx);
            _put(c, '"/></g>');
        }
    }

    function _footer(Ctx memory c, uint32 chainId) private pure {
        _put(c, '</g><path d="M0 1000h1000v90H0z" style="fill:#121212"/><text class="n" x="48" y="1034">');
        uint256 e = c.edition;
        _put(
            c,
            e == 0
                ? "INTEGRITY"
                : e == 1
                    ? "ANOMALY"
                    : e == 2
                        ? "FRACTURE"
                        : e == 3
                            ? "ABSENCE"
                            : e == 4 ? "RESIDUE" : e == 5 ? "ECHO" : e == 6 ? "RECONSTRUCTION" : "MEMORY"
        );
        _ch(c, " ");
        _num(c, int256(e + 1));
        _put(c, '/8</text><text class="n" x="48" y="1062">');
        if (chainId != 0) _put(c, "0x"); // chain id 0 is Bitcoin, whose ids carry no prefix
        uint256 p = c.p;
        bytes32 h = c.h;
        assembly {
            for { let i := 0 } lt(i, 32) { i := add(i, 1) } {
                let v := byte(i, h)
                mstore8(add(p, shl(1, i)), byte(shr(4, v), "0123456789abcdef"))
                mstore8(add(add(p, shl(1, i)), 1), byte(and(v, 15), "0123456789abcdef"))
            }
        }
        c.p = p + 64;
        _put(c, "</text></svg>");
    }

    // --------------------------------------------------------------- geometry

    /// @dev x of the fracture at height y, before the field is rotated.
    function _fault(Ctx memory c, int256 y) private pure returns (int256) {
        if (c.stepped) {
            int256 st = _fdiv(y - 100, 200);
            if (st < 0) st = 0;
            if (st > 3) st = 3;
            return 100 + 50 * (c.fa + (c.fb - c.fa) * st / 3);
        }
        int256 d = y - 100;
        if (d < 0) d = 0;
        if (d > 800) d = 800;
        return 100 + c.fa + (c.fb - c.fa) * d / 800;
    }

    /// @dev Outer edge of the field at height y: left edge for sd < 0, right edge otherwise.
    function _edge(Ctx memory c, int256 y, int256 sd) private pure returns (int256) {
        int256 t = (y - 500) * 5 / 2; // (y - 500) / 400, times 1000
        int256 at = t < 0 ? -t : t;
        uint256 mode = c.mode;
        int256 u;
        if (sd < 0) {
            if (mode == 0) return 150 + at * 82 / 1000;
            if (mode == 1) return 150 + _sin1000(t * 326 / 1000 + c.phase) * 58 / 1000;
            if (mode == 2) return 150 + _fdiv(t * 3 + 500, 1000) * 24;
            return 150 + at * 120 / 1000;
        }
        if (mode == 0) {
            u = t + 250;
            if (u < 0) u = -u;
            return 850 - u * 74 / 1000;
        }
        if (mode == 1) return 850 - _sin1000(t * 326 / 1000 + c.phase + 256) * 64 / 1000;
        if (mode == 2) return 850 - _fdiv(-t * 3 + 500, 1000) * 22;
        u = t - 250;
        if (u < 0) u = -u;
        return 850 - u * 100 / 1000;
    }

    /// @dev Sine of an angle given in 1/1024 turns, times 1000 (Bhaskara approximation).
    function _sin1000(int256 a) private pure returns (int256) {
        a = ((a % 1024) + 1024) % 1024;
        bool neg = a >= 512;
        if (neg) a -= 512;
        int256 p = a * (512 - a);
        int256 v = 4000 * p / (327680 - p);
        return neg ? -v : v;
    }

    /// @dev Floor division for b > 0. Solidity's `/` truncates toward zero.
    function _fdiv(int256 a, int256 b) private pure returns (int256 q) {
        q = a / b;
        if (a < 0 && a % b != 0) --q;
    }

    // ----------------------------------------------------------------- stream

    /// @dev mulberry32 step, then scale to 0..n-1: floor(u32 * n / 2^32).
    function _r(Ctx memory c, uint256 n) private pure returns (uint256) {
        unchecked {
            uint256 s = (c.s + 0x6D2B79F5) & M32;
            c.s = s;
            uint256 t = ((s ^ (s >> 15)) * (1 | s)) & M32;
            t = ((t + (((t ^ (t >> 7)) * (61 | t)) & M32)) & M32) ^ t;
            return ((t ^ (t >> 14)) * n) >> 32;
        }
    }

    function _byte(Ctx memory c, uint256 i) private pure returns (uint256) {
        return uint8(c.h[i]);
    }

    // ----------------------------------------------------------------- writer

    function _put(Ctx memory c, string memory s) private pure {
        uint256 p = c.p;
        assembly {
            let l := mload(s)
            mcopy(p, add(s, 32), l)
            p := add(p, l)
        }
        c.p = p;
    }

    function _ch(Ctx memory c, bytes1 ch) private pure {
        uint256 p = c.p;
        assembly {
            mstore8(p, byte(0, ch))
        }
        c.p = p + 1;
    }

    /// @dev One palette colour, "#rrggbb".
    function _col(Ctx memory c, uint256 i) private pure {
        uint256 p = c.p;
        uint256 src = c.pal + i * 7;
        assembly {
            mcopy(p, src, 7)
        }
        c.p = p + 7;
    }

    /// @dev Decimal, with a leading "-" for negatives, as JavaScript prints a whole number.
    function _num(Ctx memory c, int256 v) private pure {
        unchecked {
            uint256 p = c.p;
            uint256 u;
            if (v < 0) {
                assembly {
                    mstore8(p, 0x2d)
                }
                ++p;
                u = uint256(-v);
            } else {
                u = uint256(v);
            }
            uint256 q = p + 1;
            for (uint256 t = u; t >= 10; t /= 10) {
                ++q;
            }
            c.p = q;
            do {
                --q;
                assembly {
                    mstore8(q, add(48, mod(u, 10)))
                }
                u /= 10;
            } while (u != 0);
        }
    }

    /// @dev "M x1 y1 x2 y2 x3 y3 x4 y4Z"
    function _quad(Ctx memory c, int256 x1, int256 y1, int256 x2, int256 y2, int256 x3, int256 y3, int256 x4, int256 y4)
        private
        pure
    {
        _ch(c, "M");
        _num(c, x1);
        _ch(c, " ");
        _num(c, y1);
        _ch(c, " ");
        _num(c, x2);
        _ch(c, " ");
        _num(c, y2);
        _ch(c, " ");
        _num(c, x3);
        _ch(c, " ");
        _num(c, y3);
        _ch(c, " ");
        _num(c, x4);
        _ch(c, " ");
        _num(c, y4);
        _ch(c, "Z");
    }
}
