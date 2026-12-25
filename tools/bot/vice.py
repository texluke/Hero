"""Minimal client for the VICE binary monitor (x64sc -binarymonitor).

Protocol: https://vice-emu.sourceforge.io/vice_13.html (binary remote monitor).
Only what the bot needs: memory get/set, checkpoints, continue, display get.
"""
import socket, struct, time, subprocess, os

STX, API = 0x02, 0x02
CMD_MEM_GET, CMD_MEM_SET = 0x01, 0x02
CMD_CHECKPOINT_SET = 0x12
CMD_DISPLAY_GET = 0x84
CMD_EXIT = 0xAA          # continue
CMD_QUIT = 0xBB
RESP_STOPPED, RESP_RESUMED = 0x62, 0x63
EVENT_ID = 0xFFFFFFFF


class Vice:
    def __init__(self, prg, port=6502, ntsc=False, warp=True, extra=()):
        args = ['x64sc', '-default', '-silent', '-sounddev', 'dummy',
                '-binarymonitor', '-binarymonitoraddress', 'ip4://127.0.0.1:%d' % port,
                '-autostartprgmode', '1', '-autostart', prg]
        if warp:
            args.insert(1, '-warp')
        if ntsc:
            args.insert(1, '-ntsc')
        args[-4:-4] = list(extra)   # before the autostart options, after -default
        self.proc = subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.req = 0
        for _ in range(100):
            try:
                self.sock = socket.create_connection(('127.0.0.1', port))
                break
            except OSError:
                time.sleep(0.1)
        else:
            raise RuntimeError('VICE binary monitor not reachable')
        self.buf = b''
        self.stopped = True     # connecting stops the emulation

    # ---- low level ----
    def _recv(self, n):
        while len(self.buf) < n:
            d = self.sock.recv(65536)
            if not d:
                raise RuntimeError('VICE closed the connection')
            self.buf += d
        out, self.buf = self.buf[:n], self.buf[n:]
        return out

    def _read_response(self):
        head = self._recv(12)
        stx, api, length, rtype, err, rid = struct.unpack('<BBIBBI', head)
        body = self._recv(length)
        if rtype == RESP_STOPPED:
            self.stopped = True
        elif rtype == RESP_RESUMED:
            self.stopped = False
        return rtype, err, rid, body

    def command(self, cmd, body=b''):
        self.req += 1
        rid = self.req
        self.sock.sendall(struct.pack('<BBIIB', STX, API, len(body), rid, cmd) + body)
        while True:
            rtype, err, r, b = self._read_response()
            if r == rid:
                if err:
                    raise RuntimeError('VICE error %02x on command %02x' % (err, cmd))
                return b

    # ---- memory ----
    def read(self, addr, length):
        body = struct.pack('<BHHBH', 0, addr, addr + length - 1, 0, 0)
        b = self.command(CMD_MEM_GET, body)
        n = struct.unpack('<H', b[:2])[0]
        return b[2:2 + n]

    def write(self, addr, data):
        data = bytes(data)
        body = struct.pack('<BHHBH', 0, addr, addr + len(data) - 1, 0, 0) + data
        self.command(CMD_MEM_SET, body)

    # ---- execution ----
    def checkpoint(self, addr):
        """Stop every time the CPU executes addr."""
        self.command(CMD_CHECKPOINT_SET, struct.pack('<HHBBBB', addr, addr, 1, 1, 4, 0))

    def run_to_stop(self, timeout=30):
        """Continue until a checkpoint stops the emulation again."""
        self.command(CMD_EXIT)
        self.sock.settimeout(timeout)
        try:
            while True:
                rtype, err, rid, body = self._read_response()
                if rtype == RESP_STOPPED:
                    return
        finally:
            self.sock.settimeout(None)

    # ---- screen ----
    def display(self):
        """(width, height, bytes of palette indexes) of the visible screen."""
        b = self.command(CMD_DISPLAY_GET, struct.pack('<BB', 1, 0))
        (info_len, w, h, ox, oy, iw, ih, bpp) = struct.unpack('<IHHHHHHB', b[:17])
        buf_len = struct.unpack('<I', b[4 + info_len:8 + info_len])[0]
        pix = b[8 + info_len:8 + info_len + buf_len]
        rows = [pix[(oy + y) * w + ox:(oy + y) * w + ox + iw] for y in range(ih)]
        return iw, ih, b''.join(rows)

    def close(self):
        try:
            self.command(CMD_QUIT)
        except Exception:
            pass
        try:
            self.proc.wait(3)
        except Exception:
            self.proc.kill()


PALETTE = [(0, 0, 0), (255, 255, 255), (136, 57, 50), (103, 182, 189), (139, 63, 150),
           (85, 160, 73), (64, 49, 141), (191, 206, 114), (139, 84, 41), (87, 66, 0),
           (184, 105, 98), (80, 80, 80), (120, 120, 120), (148, 224, 137), (120, 105, 196),
           (159, 159, 159)]


def save_png(path, w, h, pix):
    from PIL import Image
    im = Image.new('RGB', (w, h))
    im.putdata([PALETTE[p & 15] for p in pix])
    im.save(path)
