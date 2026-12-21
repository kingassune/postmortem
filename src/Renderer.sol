// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Incident, IRenderer} from "./Types.sol";

/// @title Renderer
/// @notice Pure SVG generator for the "Raw + glitch II" artwork. Same incident and edition always
/// give the same bytes. No storage, no owner, no external calls.
///
/// This contract is a port of `art/reference/rawglitch2.js`, which is the specification. It must
/// return byte-for-byte what the reference returns; `test_artMatchesReference_all2048` checks
/// that for every token id. Read the reference alongside this file: names follow it.
///
/// What the record controls: `lossTier` the size of the block and the tally, `vulnClass` the form
/// of the break, `year` the palette era and the struck-out date, `txHash` everything else
/// (composition, fracture, surfaces, slices, the 64 bars at the foot), `label` the caption.
/// The edition picks one of eight readings of the same block.
///
/// Arithmetic: geometry is int256. Solidity's `/` and `%` truncate toward zero and follow the sign
/// of the dividend, exactly like the reference's `tdiv` and `%`. The random stream is 32-bit and
/// wraps, so it is masked by hand. Draw order is part of the specification: every random number
/// is drawn in the reference's order, including those of slabs that are then left out.
///
/// Two places in the reference mix float division into an expression and truncate once at the end
/// (`outer + side*(R-30)*W/365 | 0` and `fm*(100-z)/100 | 0`). Both equal truncating the exact
/// rational, which is what the integer expression below computes.
///
/// Arithmetic is unchecked throughout. Nothing here can overflow: every input is bounded (year
/// 1000..9999, class 0..7, tier 1..5, a 32-bit stream, a 32-byte hash), so every intermediate is
/// far below 2^63. It also keeps the runtime under the 24,576-byte limit. Array indexing is still
/// checked.
///
/// Output is written into one pre-allocated buffer. Every write checks the end of the buffer and
/// reverts with `Overflow` rather than write past it.
contract Renderer is IRenderer {
    error Overflow();
    error BadIncident();

    uint256 private constant EDITIONS = 8;
    /// @dev Output buffer. The largest of the 2,048 plates is about 12.2 KB.
    uint256 private constant CAP = 20_000;
    uint256 private constant M32 = 0xffffffff;
    /// @dev Block half-width and extrusion depth by loss tier (index 0 unused), 16 bits each.
    uint256 private constant HW = (190 << 16) | (270 << 32) | (365 << 48) | (455 << 64) | (600 << 80);
    uint256 private constant DEP = (16 << 16) | (24 << 32) | (34 << 48) | (46 << 64) | (62 << 80);

    /// @dev ground, ink, mid, accent, etch, line: 6 colours of 7 bytes for each of 12 palettes.
    bytes private constant PALETTES = "#ddd2ba#23211d#887f73#a8301f#ddd2ba#23211d"
        "#07120f#b5dcc0#2c5a45#d3e08a#b5dcc0#b5dcc0" "#0f1822#bcd6e4#33586f#d9a860#bcd6e4#bcd6e4"
        "#1d1013#e2d6c4#a32a26#c98a3c#1d1013#e2d6c4" "#e9dfc6#141414#1f52c4#e2301f#f5c518#141414"
        "#121212#efe6d2#d92b1e#f5c518#121212#efe6d2" "#f0b712#141414#c9361f#157f7a#fbf2dc#141414"
        "#3d86c6#141414#efe6d2#e2301f#141414#141414" "#dd2f20#141414#f3ead6#f5c518#141414#141414"
        "#f3a6b8#16130f#e2301f#1f43c4#f3a6b8#16130f" "#0d4a3e#f1e8d4#f08aa4#e8f23a#0d4a3e#f1e8d4"
        "#2a2fc9#f3ead6#101018#ff5a26#f3ead6#f3ead6";

    struct Ctx {
        uint256 p; // write pointer into the output buffer
        uint256 end; // first byte past the buffer
        uint256 s; // random stream state, 32 bits
        uint256 pal; // memory address of the chosen palette (42 bytes)
        bytes32 h;
        uint256 ed;
        int256 cls; // vulnClass 0..7
        int256 tier; // lossTier 1..5
        int256 W; // block half-width
        int256 H; // block half-height
        int256 cx;
        int256 cy;
        int256 D; // extrusion depth
        int256 y0;
        int256 axis; // rotation of the plate, degrees
        int256 fa; // fracture start offset
        int256 fb; // fracture end offset
        bool stepped;
        int256 prof; // edge profile 0..3
        int256 pick; // slab that edition 1 displaces
        int256 span; // slab that class 3 bridges
        int256 sgx;
        int256 sgy;
        int256 fm; // fracture x at the block centre
        int256[] rl; // row bounds (top, bottom pairs), left side
        int256[] rr; // right side; the same array as `rl` unless class 1
    }

    /// @dev One slab, as the reference's list entry. `c` holds x1 y1 x2 y2 x3 y3 x4 y4.
    struct Slab {
        int256[8] c;
        int256 t; // top and bottom after the class 1 shift
        int256 b;
        int256 tone;
        int256 tex;
        int256 s1;
        int256 s2;
        int256 keep;
        int256 sl;
    }

    /// @dev The box a surface texture is drawn in.
    struct Surf {
        int256 lf;
        int256 rt;
        int256 yt;
        int256 yb;
        int256 s1;
        int256 s2;
        bytes1 e; // 'i' on the middle tones, 'j' otherwise
    }

    function render(Incident calldata inc, uint8 edition) external pure returns (string memory) {
        unchecked {
            require(edition < EDITIONS, "edition");
            if (inc.vulnClass > 7 || inc.lossTier < 1 || inc.lossTier > 5 || inc.year < 1000 || inc.year > 9999) {
                revert BadIncident();
            }
            bytes memory buf = new bytes(CAP);
            Ctx memory c;
            uint256 start;
            assembly {
                start := add(buf, 32)
            }
            c.p = start;
            c.end = start + CAP;
            c.h = inc.txHash;
            c.ed = edition;
            c.cls = int256(uint256(inc.vulnClass));
            c.tier = int256(uint256(inc.lossTier));

            // random stream: FNV-style fold of the hash, then mulberry32
            {
                uint256 s = 0x811c9dc5;
                for (uint256 k; k < 8; ++k) {
                    s = ((s ^ ((uint256(c.h) >> (224 - 32 * k)) & M32)) * 0x01000193) & M32;
                }
                c.s = s;
            }
            uint256 b0 = _byte(c, 0);
            c.stepped = (b0 & 4) != 0;
            c.axis = int256((b0 & 3) * 90);
            {
                uint256 y = inc.year;
                uint256 era = y < 2016 ? 0 : y < 2020 ? 1 : y < 2022 ? 2 : y < 2024 ? 3 : 4;
                uint256 pal = era * 2 + _r(c, 4);
                bytes memory palettes = PALETTES;
                assembly {
                    pal := add(add(palettes, 32), mul(pal, 42))
                }
                c.pal = pal;
            }

            _head(c);
            _block(c);
            _body(c);
            _put(c, "</g></g>");
            _hand(c, inc.year);
            _put(c, "</g>");
            _bands(c);
            _put(c, "</g>");
            _footer(c, inc);

            uint256 len = c.p - start;
            assembly {
                mstore(buf, len)
            }
            return string(buf);
        }
    }

    function className(uint8 vulnClass) external pure returns (string memory) {
        unchecked {
            if (vulnClass == 0) return "Reentrancy";
            if (vulnClass == 1) return "Oracle Manipulation";
            if (vulnClass == 2) return "Access Control";
            if (vulnClass == 3) return "Bridge";
            if (vulnClass == 4) return "Logic Error";
            if (vulnClass == 5) return "Key Compromise";
            if (vulnClass == 6) return "Flash Loan";
            return "Other";
        }
    }

    // ------------------------------------------------------------------ parts

    /// @dev Everything up to and including the opening of the rotated group.
    function _head(Ctx memory c) private pure {
        unchecked {
            uint256 ed = c.ed;
            bool wire = ed == 6;
            _put(
                c,
                '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1000" width="1000" height="1000"><style>path{fill:none}.g{fill:'
            );
            _col(c, 0);
            _put(c, "}.k,.m,.c,.s,.d,.o{stroke:");
            _col(c, 5);
            _put(c, ";stroke-width:");
            _num(c, c.tier < 3 ? int256(4) : int256(5));
            _put(c, ";stroke-linejoin:round}");
            if (wire) {
                _put(c, ".k,.m,.c,.s,.d{fill:");
                _col(c, 0);
                _put(c, "}.c{fill:");
                _col(c, 3);
                _put(c, "}");
            } else {
                _put(c, ".k{fill:");
                _col(c, 1);
                _put(c, "}.m{fill:");
                _col(c, 2);
                _put(c, "}.c,.s{fill:");
                _col(c, 3);
                _put(c, "}.d{fill:");
                _col(c, 5);
                _put(c, "}");
            }
            _put(c, ".i{stroke:");
            _col(c, wire ? 5 : 0);
            _put(c, "}.j{stroke:");
            _col(c, wire ? 5 : 4);
            _put(c, "}.u{stroke-width:1.6}.r{stroke-linecap:round}.f,.b{stroke:");
            _col(c, 3);
            _put(c, ";stroke-width:");
            _num(c, ed == 2 ? int256(9) : int256(5));
            _put(c, "}.b{stroke-width:9}.z{stroke:");
            _col(c, 3);
            _put(c, ";stroke-width:3}.y{stroke:");
            _col(c, 5);
            _put(c, ";stroke-width:");
            _put(c, c.tier < 3 ? "2.6" : "3"); // the tally scale is above 6 only for tiers 1 and 2
            _put(c, ";stroke-linecap:round;stroke-linejoin:round}.x{stroke:");
            _col(c, 3);
            _put(c, "}.h{stroke:");
            _col(c, 5);
            _put(c, ";stroke-width:");
            _num(c, c.tier < 3 ? int256(13) : int256(8));
            _put(
                c,
                ";stroke-linecap:round}text{font:15px monospace;fill:#efe6d2}.w{stroke:#efe6d2}</style>"
                '<filter id="x" color-interpolation-filters="sRGB" x="0" y="0" width="1" height="1">'
                '<feColorMatrix values="1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0"/><feOffset dx="-'
            );
            int256 ch = int256(uint256(uint8(bytes8(hex"03060d0605090307")[ed])));
            _num(c, ch);
            _put(
                c,
                '" result="r"/><feColorMatrix in="SourceGraphic" values="0 0 0 0 0 0 1 0 0 0 0 0 1 0 0 0 0 0 1 0"/><feOffset dx="'
            );
            _num(c, ch);
            _put(
                c,
                '"/><feBlend in2="r" mode="screen"/></filter>'
                '<filter id="w" color-interpolation-filters="sRGB" filterUnits="userSpaceOnUse" x="-120" y="-60" width="1240" height="1120">'
                '<feTurbulence baseFrequency=".03" numOctaves="2" seed="'
            );
            _num(c, _b(c, 0) + 1);
            _put(c, '"/><feDisplacementMap in="SourceGraphic" scale="');
            _put(c, ed == 0 ? "6" : "9");
            _put(c, '">');
            if (ed != 0) {
                _put(c, '<animate attributeName="scale" values="9;9;9;9;');
                _put(c, ed == 2 ? "44" : "28");
                _put(c, ';9;9;14;9" dur="7s" repeatCount="indefinite" calcMode="discrete"/>');
            }
            _put(c, "</feDisplacementMap></filter>");
            if (ed == 7) _memory(c);
            _put(
                c,
                '<path class="g" d="M0 0h1000v1000H0z"/><g filter="url(#x)"><path class="g" d="M-60-20h1120v1040H-60z"/>'
                '<g id="a" filter="url(#w)"><g'
            );
            if (ed == 7) _put(c, ' clip-path="url(#m)"');
            _put(c, '><g transform="rotate(');
            _num(c, c.axis);
            _put(c, ' 500 470)">');
        }
    }

    /// @dev Edition 7: horizontal bands of the plate are cut away.
    function _memory(Ctx memory c) private pure {
        unchecked {
            _put(c, '<clipPath id="m"><path d="');
            int256 my;
            for (uint256 i; i < 22 && my < 940; ++i) {
                int256 on = 36 - int256(i) + _b(c, i) % 16;
                int256 off = 5 + int256(i) + _b(c, 31 - i) % 9;
                _put(c, "M-60 ");
                _num(c, my);
                _put(c, "h1120v");
                _num(c, on);
                _put(c, "H-60z");
                my += on + off;
            }
            _put(c, '"/></clipPath>');
        }
    }

    /// @dev The block's size, place and rows: every draw before the first slab, in the reference's order.
    function _block(Ctx memory c) private pure {
        unchecked {
            int256 tier = c.tier;
            int256 W = int256((HW >> (16 * uint256(tier))) & 0xffff);
            c.W = W;
            int256 H = W * (78 + _ri(c, 45)) / 100;
            if (tier == 5) H = W;
            c.H = H;
            c.sgx = _ri(c, 2) != 0 ? int256(1) : int256(-1);
            c.sgy = _ri(c, 2) != 0 ? int256(1) : int256(-1);
            c.cx = 500 + c.sgx * (tier == 1 ? 90 + _ri(c, 110) : tier == 2 ? 40 + _ri(c, 80) : _ri(c, 40));
            c.cy = 470 + c.sgy * (tier == 1 ? 60 + _ri(c, 110) : tier == 2 ? 30 + _ri(c, 60) : _ri(c, 30));
            c.D = int256((DEP >> (16 * uint256(tier))) & 0xffff);
            c.fa = -W + 2 * W * (28 + _b(c, 1) % 45) / 100;
            c.fb = -W + 2 * W * (28 + _b(c, 2) % 45) / 100;
            c.y0 = c.cy - H;
            c.prof = _ri(c, 4);
            _r(c, 4); // drawn and unused in the reference
            int256 pick = _ri(c, 5);
            int256 n0 = (tier == 1 ? int256(4) : int256(5)) + _ri(c, 4);
            c.rl = _rows(c, uint256(n0));
            c.rr = c.cls == 1 ? _rows(c, 3 + _r(c, 8)) : c.rl;
            c.pick = pick % n0;
            c.span = 1 + _ri(c, uint256(n0 - 1));
        }
    }

    function _rows(Ctx memory c, uint256 n) private pure returns (int256[] memory rows) {
        unchecked {
            int256[] memory a = new int256[](n);
            int256 total;
            for (uint256 j; j < n; ++j) {
                a[j] = 420 + _ri(c, 1500);
                total += a[j];
            }
            rows = new int256[](2 * n);
            int256 y = c.y0;
            for (uint256 j; j < n; ++j) {
                int256 h = 2 * c.H * a[j] / total;
                rows[2 * j] = y;
                rows[2 * j + 1] = y + h;
                y += h;
            }
        }
    }

    /// @dev The block and everything drawn on it, inside the rotated group.
    function _body(Ctx memory c) private pure {
        unchecked {
            int256 tier = c.tier;
            if (c.ed == 5) {
                // the silhouette is needed before the slabs: run the slabs once without drawing them
                _put(c, '<path id="e" class="z" d="');
                uint256 saved = c.s;
                _slabs(c, true);
                c.s = saved;
                _put(c, '"/>');
                for (int256 n = 1; n <= 3; ++n) {
                    _put(c, '<use href="#e" x="');
                    _num(c, c.sgx * -n * (18 + tier * 8));
                    _put(c, '" y="');
                    _num(c, c.sgy * -n * (14 + tier * 6));
                    _put(c, '"/>');
                }
            }
            _put(c, '<g id="b">');
            _slabs(c, false);
            c.fm = _fault(c, c.cy, -1);
            _fracture(c);
            if (c.cls == 5) _boreWound(c);
            if (c.cls == 2) _doorWound(c);
            _put(c, "</g>");
            if (c.cls == 0) _selfCopies(c);
            if (c.ed == 6) _stitches(c);
            if (c.ed == 4) _dust(c);
        }
    }

    function _slabs(Ctx memory c, bool silhouette) private pure {
        unchecked {
            for (int256 side = -1; side <= 1; side += 2) {
                int256[] memory rs = side < 0 ? c.rl : c.rr;
                uint256 n = rs.length / 2;
                Slab[] memory list = new Slab[](n);
                uint256 m;
                for (uint256 i; i < n; ++i) {
                    if (_plan(c, list[m], side, int256(i), rs[2 * i], rs[2 * i + 1])) ++m;
                }
                // right side is drawn back to front; edition 1 draws its displaced slab last
                uint256[] memory ord = new uint256[](m);
                for (uint256 j; j < m; ++j) {
                    ord[j] = side > 0 ? m - 1 - j : j;
                }
                if (c.ed == 1) {
                    for (uint256 j; j < m; ++j) {
                        if (list[ord[j]].tone == 0) {
                            uint256 hot = ord[j];
                            for (uint256 q = j; q + 1 < m; ++q) {
                                ord[q] = ord[q + 1];
                            }
                            ord[m - 1] = hot;
                            break;
                        }
                    }
                }
                for (uint256 j; j < m; ++j) {
                    if (silhouette) _poly(c, list[ord[j]].c);
                    else _emit(c, list[ord[j]], side);
                }
            }
        }
    }

    /// @dev Draws the 8 numbers of one slab, then decides whether it is kept. Returns false when
    /// it is left out; the draws are made either way.
    function _plan(Ctx memory c, Slab memory L, int256 side, int256 i, int256 t, int256 b) private pure returns (bool) {
        unchecked {
            int256 W = c.W;
            // outer edges; the random jitter is added before one truncation, as in the reference
            L.c[0] = (_outer(c, t, side) * 365 + side * (_ri(c, 61) - 30) * W) / 365;
            L.c[6] = (_outer(c, b, side) * 365 + side * (_ri(c, 61) - 30) * W) / 365;
            L.tone = _ri(c, 100);
            L.tex = _ri(c, 9);
            L.keep = _ri(c, 100);
            L.s1 = 1 + _ri(c, 99);
            L.s2 = 1 + _ri(c, 99);
            L.sl = _ri(c, 41) - 20;
            if (c.ed == 3 && side == (_b(c, 3) & 1 != 0 ? int256(1) : int256(-1))) return false;
            L.t = t;
            L.b = b;
            _inner(c, L, side, i);
            return _adjust(c, L, side, i);
        }
    }

    /// @dev Inner (fracture) edges, kept clear of the outer ones. Fills c[0], c[2], c[4], c[6].
    function _inner(Ctx memory c, Slab memory L, int256 side, int256 i) private pure {
        unchecked {
            int256 W = c.W;
            uint256 ed = c.ed;
            int256 gap = ed == 2 ? W * 9 / 100 + 6 : ed == 6 ? W * 5 / 100 + 5 : int256(3);
            if (c.cls == 3 && i != c.span && ed != 1) gap += W * 26 / 100;
            if (c.cls == 3 && i == c.span && ed == 2) gap = 2;
            int256 i1 = _fault(c, L.t, i) + side * gap;
            int256 i2 = _fault(c, L.b - 1, i) + side * gap;
            if (c.cls == 1 && side > 0) {
                int256 sh = c.H * 16 / 100;
                L.t += sh;
                L.b += sh;
            }
            if (side * (L.c[0] - i1) < 12) L.c[0] = i1 + side * 12;
            if (side * (L.c[6] - i2) < 12) L.c[6] = i2 + side * 12;
            L.c[2] = i1;
            L.c[4] = i2;
        }
    }

    /// @dev Edition and class displacements; writes the final corners. False when edition 4 drops the slab.
    function _adjust(Ctx memory c, Slab memory L, int256 side, int256 i) private pure returns (bool) {
        unchecked {
            int256 W = c.W;
            uint256 ed = c.ed;
            int256 dx;
            int256 dy;
            bool hot;
            if (ed == 1 && i == c.pick && side == (_b(c, 4) & 1 != 0 ? int256(1) : int256(-1))) {
                dx = (c.tier == 5 ? int256(-1) : int256(1)) * side * (W * (30 + L.s1 % 20) / 100);
                hot = true;
            }
            if (ed == 2) {
                dx = side * (W * 7 / 100);
                dy = side * (c.H * 12 / 100);
            }
            if (ed == 4) {
                if (L.keep < 22) return false;
                _remnant(L, side);
                dy = (L.keep - 50) * c.H / 400;
            }
            int256 q1;
            if (c.cls == 7) {
                q1 = L.sl * W / 260;
                dx += (L.s2 - 50) * W / 500;
            }
            int256 t = L.t + dy;
            int256 b = L.b + dy;
            L.c = [L.c[0] + dx, t + q1, L.c[2] + dx, t - q1, L.c[4] + dx, b - q1, L.c[6] + dx, b + q1];
            L.tone = hot ? int256(0) : L.tone < 16 ? int256(16) : L.tone;
            return true;
        }
    }

    /// @dev Edition 4: only a remnant of the slab is left beside the fracture.
    function _remnant(Slab memory L, int256 side) private pure {
        unchecked {
            int256 fr = 8 + L.keep % 30;
            int256 i1 = L.c[2];
            int256 i2 = L.c[4];
            int256 o1 = i1 + (L.c[0] - i1) * fr / 100;
            int256 o2 = i2 + (L.c[6] - i2) * (fr + 6) / 100;
            if (side * (o1 - i1) < 8) o1 = i1 + side * 8;
            if (side * (o2 - i2) < 8) o2 = i2 + side * 8;
            L.c[0] = o1;
            L.c[6] = o2;
        }
    }

    /// @dev One slab: two extruded faces, the face itself, and its surface.
    function _emit(Ctx memory c, Slab memory L, int256 side) private pure {
        unchecked {
            int256 o = -side * c.D;
            int256[8] memory a = L.c;
            _put(c, '<path class="s" d="');
            if (side < 0) _extrude(c, a, 0, 2, o);
            else _extrude(c, a, 6, 4, o);
            _put(c, '"/><path class="d" d="');
            _extrude(c, a, 2, 4, o);
            _put(c, '"/><path class="');
            _ch(c, L.tone < 16 ? bytes1("c") : L.tone < 56 ? bytes1("k") : bytes1("m"));
            _put(c, '" d="');
            _poly(c, a);
            _put(c, '"/>');
            _surface(c, L);
        }
    }

    /// @dev Surface of a slab: ledger lines, redaction, ticks, etching, halftone, character cells, or nothing.
    function _surface(Ctx memory c, Slab memory L) private pure {
        unchecked {
            int256[8] memory a = L.c;
            Surf memory S;
            S.lf = _max(_min(a[0], a[2]), _min(a[4], a[6])) + 9;
            S.rt = _min(_max(a[0], a[2]), _max(a[4], a[6])) - 9;
            S.yt = _max(a[1], a[3]);
            S.yb = _min(a[5], a[7]);
            if (S.rt - S.lf <= 24 || S.yb - S.yt <= 16) return;
            S.s1 = L.s1;
            S.s2 = L.s2;
            S.e = L.tone >= 16 && L.tone < 56 ? bytes1("i") : bytes1("j");
            int256 tex = L.tex;
            if (tex == 0 || tex == 8) _ruled(c, S);
            else if (tex == 1 || tex == 7) _redaction(c, S);
            else if (tex == 2) _ticks(c, S);
            else if (tex == 3) _etched(c, S);
            else if (tex == 5) _halftone(c, S);
            else if (tex == 6) _cells(c, S);
        }
    }

    function _ruled(Ctx memory c, Surf memory S) private pure {
        unchecked {
            _put(c, '<path class="');
            _ch(c, S.e);
            _put(c, ' u" d="');
            int256 w = S.rt - S.lf;
            int256 st = 7 + S.s1 % 7;
            int256 wa = w / 5;
            int256 wb = w / 3;
            for (int256 k = S.yt + st; k < S.yb - 4; k += st) {
                _sn(c, "M", S.lf + (S.s2 * k) % wa);
                _sn(c, " ", k);
                _sn(c, "H", S.rt - (S.s1 * k) % wb);
            }
            _put(c, '"/>');
        }
    }

    function _redaction(Ctx memory c, Surf memory S) private pure {
        unchecked {
            int256 h = S.yb - S.yt;
            int256 w = S.rt - S.lf;
            int256 bh = h > 90 ? int256(18) : h > 40 ? int256(11) : int256(6);
            _put(c, '<path class="');
            _ch(c, S.e);
            _put(c, '" stroke-width="');
            _num(c, bh);
            _put(c, '" stroke-dasharray="');
            _num(c, 20 + S.s1);
            _put(c, " 7 ");
            _num(c, 8 + S.s2);
            _put(c, " 9 ");
            _num(c, 30 + S.s1 % 37);
            _put(c, ' 6" d="');
            int256 rw;
            for (int256 k = S.yt + bh; k < S.yb - bh / 2 && rw < 6; k += bh * 2) {
                _sn(c, "M", S.lf);
                _sn(c, " ", k);
                _sn(c, "H", rw % 3 == 2 ? S.lf + w * S.s1 / 100 : S.rt);
                ++rw;
            }
            _put(c, '"/>');
        }
    }

    function _ticks(Ctx memory c, Surf memory S) private pure {
        unchecked {
            _put(c, '<path class="');
            _ch(c, S.e);
            _put(c, '" stroke-width="');
            _num(c, (S.yb - S.yt) * (35 + S.s1 % 40) / 100);
            _put(c, '" stroke-dasharray="');
            _num(c, 1 + S.s1 % 4);
            _sn(c, " ", 4 + S.s2 % 7);
            _sn(c, " ", 2 + S.s2 % 9);
            _sn(c, " ", 3 + S.s1 % 5);
            _put(c, '" d="M');
            _num(c, S.lf);
            _sn(c, " ", (S.yt + S.yb) / 2);
            _sn(c, "H", S.rt);
            _put(c, '"/>');
        }
    }

    function _etched(Ctx memory c, Surf memory S) private pure {
        unchecked {
            int256 h = S.yb - S.yt;
            int256 w = S.rt - S.lf;
            _put(c, '<path class="');
            _ch(c, S.e);
            _put(c, ' u" d="');
            for (int256 k; k < 9; ++k) {
                int256 g = S.lf + w * ((S.s1 * (k + 3) * 7) % 90) / 100;
                _sn(c, "M", g);
                _sn(c, " ", S.yt + 6 + (h - 12) * ((S.s2 * (k + 1) * 13) % 100) / 100);
                _sn(c, "H", g + (S.rt - g) * ((S.s1 + k * 29) % 100) / 100);
            }
            _put(c, '"/>');
        }
    }

    /// @dev Halftone rows, the dots growing toward one edge.
    function _halftone(Ctx memory c, Surf memory S) private pure {
        unchecked {
            int256 sp = 11 + S.s1 % 6;
            int256 nr = _min(9, (S.yb - S.yt - 6) / sp);
            for (int256 k; k < nr; ++k) {
                int256 g = S.s2 & 1 != 0 ? k : nr - 1 - k;
                _put(c, '<path class="');
                _ch(c, S.e);
                _put(c, ' r" stroke-width="');
                _num(c, 2 + (sp - 2) * (g + 1) / nr);
                _put(c, '" stroke-dasharray=".1 ');
                _num(c, sp);
                _put(c, '" d="M');
                _num(c, S.lf + 6 + (k & 1 != 0 ? sp / 2 : int256(0)));
                _sn(c, " ", S.yt + sp / 2 + 4 + k * sp);
                _sn(c, "H", S.rt - 4);
                _put(c, '"/>');
            }
        }
    }

    /// @dev Character cells: each row is drawn from two bytes of the hash.
    function _cells(Ctx memory c, Surf memory S) private pure {
        unchecked {
            int256 h = S.yb - S.yt;
            int256 ce = h > 90 ? int256(16) : h > 44 ? int256(11) : int256(7);
            int256 nr = _min(7, (h - 4) / (ce + 3));
            for (int256 k; k < nr; ++k) {
                int256 q8 = _b(c, uint256((S.s1 + k * 2) % 32));
                int256 q9 = _b(c, uint256((S.s1 + k * 2 + 1) % 32));
                _put(c, '<path class="');
                _ch(c, S.e);
                _put(c, '" stroke-width="');
                _num(c, ce);
                _put(c, '" stroke-dasharray="');
                _num(c, (1 + (q8 >> 6)) * ce);
                _sn(c, " ", (1 + ((q8 >> 4) & 1)) * ce);
                _sn(c, " ", (1 + ((q8 >> 2) & 3)) * ce);
                _sn(c, " ", (1 + (q8 & 1)) * ce);
                _sn(c, " ", (1 + ((q9 >> 5) & 3)) * ce);
                _sn(c, " ", (1 + ((q9 >> 3) & 1)) * ce);
                _put(c, '" d="M');
                _num(c, S.lf);
                _sn(c, " ", S.yt + 4 + ce / 2 + k * (ce + 3));
                _sn(c, "H", S.rt);
                _put(c, '"/>');
            }
        }
    }

    /// @dev The line of the fracture, as a staircase or a straight stroke.
    function _fracture(Ctx memory c) private pure {
        unchecked {
            int256 H = c.H;
            int256 cy = c.cy;
            int256 ya = c.y0 - 24;
            int256 ye = cy + H + 24;
            _put(c, '<path class="f" d="M');
            _num(c, _fault(c, ya, -1));
            _sn(c, " ", ya);
            if (c.stepped) {
                int256 yb = c.y0 + H / 2;
                int256 yd = c.y0 + H * 3 / 2;
                _sn(c, "V", yb);
                _sn(c, "H", _fault(c, cy - 1, -1));
                _sn(c, "V", cy);
                _sn(c, "H", _fault(c, yd - 1, -1));
                _sn(c, "V", yd);
                _sn(c, "H", _fault(c, ye, -1));
                _sn(c, "V", ye);
            } else {
                _sn(c, "L", _fault(c, ye, -1));
                _sn(c, " ", ye);
            }
            _put(c, '"/>');
        }
    }

    /// @dev Class 5: a bore through the block.
    function _boreWound(Ctx memory c) private pure {
        unchecked {
            int256 r = c.W * (22 + _b(c, 5) % 12) / 100;
            int256 fm = c.fm;
            _put(c, '<path class="s" d="');
            _circle(c, fm, c.cy, r);
            _put(c, '"/><clipPath id="v"><path d="');
            _circle(c, fm, c.cy, r);
            _put(c, '"/></clipPath><path class="g" clip-path="url(#v)" d="');
            _circle(c, fm + c.D * 3 / 4, c.cy - c.D * 3 / 4, r);
            _put(c, '"/><path class="o" d="');
            _circle(c, fm, c.cy, r);
            _put(c, '"/>');
        }
    }

    function _circle(Ctx memory c, int256 x, int256 y, int256 r) private pure {
        unchecked {
            _sn(c, "M", x - r);
            _sn(c, " ", y);
            _put(c, "a");
            _num(c, r);
            _sn(c, " ", r);
            _put(c, " 0 1 0 ");
            _num(c, 2 * r);
            _put(c, " 0a");
            _num(c, r);
            _sn(c, " ", r);
            _put(c, " 0 1 0 ");
            _num(c, -2 * r);
            _put(c, " 0");
        }
    }

    /// @dev Class 2: a doorway.
    function _doorWound(Ctx memory c) private pure {
        unchecked {
            int256 r = c.W * (17 + _b(c, 5) % 10) / 100;
            int256 dh = c.H * (50 + _b(c, 6) % 30) / 100;
            int256 bt = c.cy + c.H - c.H * 2 / 10;
            int256 x = c.fm - r;
            int256 D = c.D;
            _put(c, '<path class="s" d="');
            _door(c, x, bt, 2 * dh, 2 * r);
            _put(c, 'z"/><path class="g" d="');
            _door(c, x + D, bt, 2 * dh - D, 2 * r - D);
            _put(c, 'z"/><path class="o" d="');
            _door(c, x, bt, 2 * dh, 2 * r);
            _put(c, "zM");
            _num(c, x);
            _sn(c, " ", bt - 2 * dh);
            _sn(c, "l", D);
            _sn(c, " ", D);
            _put(c, '"/>');
        }
    }

    /// @dev "Mx bt v-hh h ww v hh" (the minus sign is literal, as in the reference).
    function _door(Ctx memory c, int256 x, int256 bt, int256 hh, int256 ww) private pure {
        unchecked {
            _sn(c, "M", x);
            _sn(c, " ", bt);
            _put(c, "v-");
            _num(c, hh);
            _sn(c, "h", ww);
            _sn(c, "v", hh);
        }
    }

    /// @dev Class 0: the block contains itself, twice, smaller.
    function _selfCopies(Ctx memory c) private pure {
        unchecked {
            int256 m = 38 + _b(c, 5) % 10;
            for (int256 n = 1; n <= 2; ++n) {
                int256 z = n == 1 ? m : m * m / 100;
                int256 X = c.fm * (100 - z) / 100;
                int256 Y = c.cy * (100 - z) / 100;
                int256 g = c.W * z * 118 / 10000;
                int256 gh = c.H * z * 118 / 10000;
                _put(c, '<path class="g o" d="M');
                _num(c, X + c.cx * z / 100 - g);
                _sn(c, " ", c.cy - gh);
                _sn(c, "h", 2 * g);
                _sn(c, "v", 2 * gh);
                _sn(c, "h", -2 * g);
                _put(c, 'z"/><use href="#b" transform="translate(');
                _num(c, X);
                _sn(c, " ", Y);
                _put(c, ") scale(.");
                if (z < 10) _ch(c, "0");
                _num(c, z);
                _put(c, ')"/>');
            }
        }
    }

    /// @dev Edition 6: five stitches across the fracture.
    function _stitches(Ctx memory c) private pure {
        unchecked {
            int256 l = c.W * 22 / 100;
            _put(c, '<path class="b" d="');
            for (int256 i; i < 5; ++i) {
                int256 sy = c.y0 + c.H * (2 * i + 1) / 5;
                _sn(c, "M", _fault(c, sy, -1) - l);
                _sn(c, " ", sy - 10);
                _put(c, "v20m0-10h");
                _num(c, 2 * l);
                _put(c, "m0-10v20");
            }
            _put(c, '"/>');
        }
    }

    /// @dev Edition 4: 26 specks of dust around the block.
    function _dust(Ctx memory c) private pure {
        unchecked {
            _put(c, '<path class="k" d="');
            for (uint256 i; i < 26; ++i) {
                int256 z = 3 + _ri(c, uint256(c.tier * 4 + 4));
                int256 x = c.cx - c.W + _ri(c, uint256(2 * c.W));
                int256 y = c.cy - c.H + _ri(c, uint256(2 * c.H));
                _sn(c, "M", x);
                _sn(c, " ", y);
                _sn(c, "h", z);
                _sn(c, "v", z);
                _put(c, "h-");
                _num(c, z);
                _ch(c, "z");
            }
            _put(c, '"/>');
        }
    }

    /// @dev Hand marks: the struck-out year and a tally, placed away from the block after rotation.
    function _hand(Ctx memory c, uint256 year) private pure {
        unchecked {
            int256 tier = c.tier;
            int256 ys = tier == 1 ? int256(9) : tier == 2 ? int256(7) : tier == 3 ? int256(5) : int256(4);
            int256 rx;
            int256 ry;
            {
                int256 ox = c.cx - 500;
                int256 oy = c.cy - 470;
                if (c.axis == 0) (rx, ry) = (ox, oy);
                else if (c.axis == 90) (rx, ry) = (-oy, ox);
                else if (c.axis == 180) (rx, ry) = (-ox, -oy);
                else (rx, ry) = (oy, -ox);
            }
            _put(c, '<g class="y" transform="translate(');
            _num(c, rx > 0 ? 46 + _b(c, 8) % 30 : 950 - ys * 70 - _b(c, 8) % 30);
            _sn(c, " ", ry > 0 ? 50 + _b(c, 9) % 24 : 880 - ys * 21 - _b(c, 9) % 24);
            _put(c, ") scale(");
            _num(c, ys);
            _put(c, ')">');
            if (tier > 2) _put(c, '<path class="g" d="M-7-5 76-6 75 27-6 26z"/>');
            uint256 div = 1000;
            for (uint256 i; i < 4; ++i) {
                _put(c, '<path transform="translate(');
                _num(c, int256(i * 18));
                _put(c, ')" d="');
                _put(c, _digit((year / div) % 10));
                _put(c, '"/>');
                div /= 10;
            }
            _put(c, '<path class="x" d="M-3 ');
            _num(c, 9 + _b(c, 12) % 5);
            _put(c, "L71 ");
            _num(c, 6 + _b(c, 13) % 8);
            _put(c, '"/></g>');
            _tally(
                c,
                rx > 0 ? 880 - tier * 18 - _b(c, 10) % 40 : 60 + _b(c, 10) % 40,
                ry > 0 ? 60 + _b(c, 11) % 30 : 820 - _b(c, 11) % 30
            );
        }
    }

    /// @dev The tally strokes (and, from tier 3, the box behind them) at (tx, ty).
    function _tally(Ctx memory c, int256 hx, int256 hy) private pure {
        unchecked {
            int256 tier = c.tier;
            int256 nt = _min(tier, 4);
            if (tier > 2) {
                _put(c, '<path class="g" d="M');
                _num(c, hx - 22);
                _sn(c, " ", hy - 16);
                _sn(c, "h", nt * 17 + 30);
                _put(c, "v92h-");
                _num(c, nt * 17 + 30);
                _put(c, 'z"/>');
            }
            _put(c, '<path class="h" d="');
            for (int256 i; i < nt; ++i) {
                _sn(c, "M", hx + i * (tier < 3 ? int256(28) : int256(17)));
                _sn(c, " ", hy + _b(c, uint256(14 + i)) % 7);
                _sn(c, "v", (tier < 3 ? int256(72) : int256(48)) + _b(c, uint256(18 + i)) % 12);
            }
            if (tier == 5) {
                _sn(c, "M", hx - 12);
                _sn(c, " ", hy + 46);
                _put(c, "l78-34");
            }
            _put(c, '"/>');
        }
    }

    /// @dev Displaced slices of the whole picture, from hash bytes 20..31.
    function _bands(Ctx memory c) private pure {
        unchecked {
            uint256 nb = uint8(bytes8(hex"0103060204040203")[c.ed]);
            for (uint256 i; i < nb; ++i) {
                _put(c, '<clipPath id="c');
                _num(c, int256(i));
                _put(c, '"><path d="M0 ');
                _num(c, 40 + (_b(c, 20 + i) * 3 + int256(i) * 97) % 840);
                _put(c, "h1000v");
                _num(c, 6 + _b(c, 23 + i) % (c.ed == 2 ? int256(64) : int256(34)));
                _put(c, 'H0z"/></clipPath><g opacity=".999" clip-path="url(#c');
                _num(c, int256(i));
                _put(c, ')"><path class="g" d="M-60 0h1120v1000H-60z"/><use href="#a" x="');
                _num(c, (_b(c, 26 + i) & 1 != 0 ? int256(1) : int256(-1)) * (16 + _b(c, 26 + i) % (20 + c.tier * 14)));
                _put(c, '"/></g>');
            }
        }
    }

    function _footer(Ctx memory c, Incident calldata inc) private pure {
        unchecked {
            _put(c, '<path d="M0 940h1000v60H0z" style="fill:#121212"/><path class="w" stroke-width="2" d="');
            bytes32 h = c.h;
            for (uint256 i; i < 64; ++i) {
                _sn(c, "M", int256(40 + i * 4));
                _put(c, " 986v-");
                _num(c, 4 + int256((uint256(h) >> (252 - 4 * i)) & 15) * 2);
            }
            _put(c, '"/><path class="w" stroke-width="1.5" d="');
            for (uint256 i; i < 8; ++i) {
                _sn(c, "M", int256(844 + i * 15));
                _put(c, " 958h10v10h-10z");
                if (i == c.ed) _put(c, "l10 10m0-10l-10 10");
            }
            _put(c, '"/><text x="320" y="967">');
            _putCalldata(c, inc.label);
            _put(c, '</text><text x="320" y="986" style="font-size:12px;opacity:.6">');
            if (inc.chainId != 0) _put(c, "0x"); // chain id 0 is Bitcoin, whose ids carry no prefix
            uint256 p = c.p;
            if (p + 64 > c.end) revert Overflow();
            assembly {
                for { let i := 0 } lt(i, 32) { i := add(i, 1) } {
                    let v := byte(i, h)
                    mstore8(add(p, shl(1, i)), byte(shr(4, v), "0123456789abcdef"))
                    mstore8(add(add(p, shl(1, i)), 1), byte(and(v, 15), "0123456789abcdef"))
                }
            }
            c.p = p + 64;
            _put(c, '</text><text x="960" y="988" text-anchor="end">');
            _put(c, _reading(c.ed));
            _put(c, "</text></svg>");
        }
    }

    function _reading(uint256 e) private pure returns (string memory) {
        unchecked {
            if (e == 0) return "INTEGRITY";
            if (e == 1) return "ANOMALY";
            if (e == 2) return "FRACTURE";
            if (e == 3) return "ABSENCE";
            if (e == 4) return "RESIDUE";
            if (e == 5) return "ECHO";
            if (e == 6) return "RECONSTRUCTION";
            return "MEMORY";
        }
    }

    function _digit(uint256 d) private pure returns (string memory) {
        unchecked {
            if (d == 0) return "M2 1 12 0 14 20 0 21z";
            if (d == 1) return "M3 4 8 0V21";
            if (d == 2) return "M0 4 7 0 13 5 0 21H14";
            if (d == 3) return "M0 1H12L5 9 13 14 8 21 0 19";
            if (d == 4) return "M9 21V0L0 14H14";
            if (d == 5) return "M13 0H2L1 9 11 8 13 16 7 21 0 19";
            if (d == 6) return "M11 0 1 12 3 21 12 20 13 12 2 11";
            if (d == 7) return "M0 1H13L4 21";
            if (d == 8) return "M4 9 1 3 7 0 12 4 1 16 6 21 13 17z";
            return "M12 10 2 9 1 2 10 0 13 4 9 21";
        }
    }

    // --------------------------------------------------------------- geometry

    /// @dev x of the fracture at height y, before the field is rotated. `row` is the slab index
    /// (class 4 offsets alternate rows), or -1 for the line itself.
    function _fault(Ctx memory c, int256 y, int256 row) private pure returns (int256) {
        unchecked {
            int256 u = (y - c.y0) * 1000 / (2 * c.H);
            if (u < 0) u = 0;
            if (u > 1000) u = 1000;
            if (c.stepped) u = u / 251 * 333;
            int256 f = c.cx + c.fa + (c.fb - c.fa) * u / 1000;
            if (c.cls == 4 && row >= 0) f += (row % 2 != 0 ? int256(1) : int256(-1)) * (c.W * 20 / 100);
            return f;
        }
    }

    /// @dev Outer edge of the block at height y: left for side < 0, right otherwise.
    function _outer(Ctx memory c, int256 y, int256 side) private pure returns (int256) {
        unchecked {
            int256 W = c.W;
            int256 u = (y - c.y0) * 1000 / (2 * c.H);
            int256 v = u < 500 ? 500 - u : u - 500;
            int256 w = W;
            if (c.cls == 6) {
                w = W * (14 + (1000 - u) * 96 / 1000) / 100;
            } else if (c.prof == 0) {
                w -= W * v * 44 / 100000;
            } else if (c.prof == 1) {
                w -= W * (500 - v) * 40 / 100000;
            } else if (c.prof == 2) {
                w -= W * (side < 0 ? u : 1000 - u) * 26 / 100000;
            }
            return c.cx + side * w;
        }
    }

    function _min(int256 a, int256 b) private pure returns (int256) {
        unchecked {
            return a < b ? a : b;
        }
    }

    function _max(int256 a, int256 b) private pure returns (int256) {
        unchecked {
            return a > b ? a : b;
        }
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

    function _ri(Ctx memory c, uint256 n) private pure returns (int256) {
        unchecked {
            return int256(_r(c, n));
        }
    }

    function _byte(Ctx memory c, uint256 i) private pure returns (uint256) {
        unchecked {
            return uint8(c.h[i]);
        }
    }

    /// @dev Hash byte i as a number.
    function _b(Ctx memory c, uint256 i) private pure returns (int256) {
        unchecked {
            return int256(uint256(uint8(c.h[i])));
        }
    }

    // ----------------------------------------------------------------- writer

    function _put(Ctx memory c, string memory s) private pure {
        unchecked {
            uint256 p = c.p;
            uint256 l = bytes(s).length;
            if (p + l > c.end) revert Overflow();
            assembly {
                mcopy(p, add(s, 32), l)
            }
            c.p = p + l;
        }
    }

    function _putCalldata(Ctx memory c, string calldata s) private pure {
        unchecked {
            uint256 p = c.p;
            uint256 l = bytes(s).length;
            if (p + l > c.end) revert Overflow();
            assembly {
                calldatacopy(p, s.offset, l)
            }
            c.p = p + l;
        }
    }

    function _ch(Ctx memory c, bytes1 ch) private pure {
        unchecked {
            uint256 p = c.p;
            if (p >= c.end) revert Overflow();
            assembly {
                mstore8(p, byte(0, ch))
            }
            c.p = p + 1;
        }
    }

    /// @dev One palette colour, "#rrggbb". Edition 7 swaps ground and ink and takes its line from the ground.
    function _col(Ctx memory c, uint256 i) private pure {
        unchecked {
            if (c.ed == 7) {
                if (i < 2) i = 1 - i;
                else if (i == 5) i = 0;
            }
            uint256 p = c.p;
            if (p + 7 > c.end) revert Overflow();
            uint256 src = c.pal + i * 7;
            assembly {
                mcopy(p, src, 7)
            }
            c.p = p + 7;
        }
    }

    /// @dev Decimal, with a leading "-" for negatives, as JavaScript prints a whole number.
    function _num(Ctx memory c, int256 v) private pure {
        unchecked {
            uint256 p = c.p;
            uint256 u;
            if (v < 0) {
                if (p >= c.end) revert Overflow();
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
            if (q > c.end) revert Overflow();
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

    /// @dev One separator or command letter, then a number.
    function _sn(Ctx memory c, bytes1 sep, int256 v) private pure {
        unchecked {
            _ch(c, sep);
            _num(c, v);
        }
    }

    /// @dev "Mx1 y1 x2 y2 ... x4 y4z"
    function _poly(Ctx memory c, int256[8] memory a) private pure {
        unchecked {
            _sn(c, "M", a[0]);
            for (uint256 i = 1; i < 8; ++i) {
                _sn(c, " ", a[i]);
            }
            _ch(c, "z");
        }
    }

    /// @dev An extruded face: from corner i to corner j, then both corners pushed by (o, -o) and back, closed with z.
    function _extrude(Ctx memory c, int256[8] memory a, uint256 i, uint256 j, int256 o) private pure {
        unchecked {
            _sn(c, "M", a[i]);
            _sn(c, " ", a[i + 1]);
            _sn(c, " ", a[j]);
            _sn(c, " ", a[j + 1]);
            _sn(c, " ", a[j] + o);
            _sn(c, " ", a[j + 1] - o);
            _sn(c, " ", a[i] + o);
            _sn(c, " ", a[i + 1] - o);
            _ch(c, "z");
        }
    }
}
