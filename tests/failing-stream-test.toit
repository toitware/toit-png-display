// Copyright (C) 2026 Toit contributors.
// Use of this source code is governed by a Zero-Clause BSD license that can
// be found in the tests/TESTS_LICENSE file.

import expect show *
import pixel-display show *
import png-display show *

/** A stream that fails after some bytes, like the socket of a closed browser. */
class FailingStream:
  remaining /int := ?
  is-closed /bool := false

  constructor .remaining:

  write data -> int:
    // Let other tasks run, as a socket would.
    yield
    if data.size > remaining: throw "CONNECTION_CLOSED"
    remaining -= data.size
    return data.size

  close -> none:
    is-closed = true

main:
  // Fails in the signature, in the first chunks, and in the pixels.
  [0, 20, 100, 3000].do: | size/int |
    driver := TrueColorPngDriver 200 200
    display := PixelDisplay.true-color driver
    add-noise display

    3.repeat:
      with-timeout --ms=20_000:
        expect-throw "CONNECTION_CLOSED":
          write-to (FailingStream size) driver display

    // The driver and the display can be used again.
    stream := FailingStream 1_000_000
    with-timeout --ms=20_000:
      write-to stream driver display
    expect stream.is-closed

/** Adds enough different colors that the image needs several chunks. */
add-noise display/PixelDisplay -> none:
  display.background = 0x102030
  400.repeat: | i/int |
    display.add
        Div
            --x=(i * 37) % 190
            --y=(i * 53) % 190
            --w=(3 + i % 7)
            --h=(3 + i % 5)
            --background=((i * 1234567) & 0xffffff)
