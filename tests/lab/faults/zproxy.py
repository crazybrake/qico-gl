# TCP proxy on :60180 to node:60179; in each direction the
# CRC of the first ZModem hex header ZRINIT ("**\x18B01...") is changed
import re, select, socket, sys
pat = re.compile(rb'\*\*\x18B01[0-9a-f]{8}[0-9a-f]{4}')
ls = socket.socket(); ls.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
ls.bind(('', 60180)); ls.listen(1)
c, _ = ls.accept(); s = socket.create_connection(('node', 60179))
peer = {c: s, s: c}; pend = {c: b'', s: b''}; done = {c: False, s: False}
name = {c: 'point->node', s: 'node->point'}
while True:
    r, _, _ = select.select([c, s], [], [], 0.2)
    if not r:
        for k in (c, s):
            if pend[k]: peer[k].sendall(pend[k]); pend[k] = b''
        continue
    for k in r:
        d = k.recv(65536)
        if not d:
            sys.exit(0)
        d = pend[k] + d
        if not done[k]:
            m = pat.search(d)
            if m:
                i = m.end() - 1
                d = d[:i] + (b'0' if d[i:i+1] != b'0' else b'1') + d[i+1:]
                done[k] = True
                print('changed the CRC of ZRINIT', name[k], flush=True)
        keep = 0 if done[k] else 17
        if keep and len(d) > keep:
            peer[k].sendall(d[:-keep]); pend[k] = d[-keep:]
        elif keep:
            pend[k] = d
        else:
            peer[k].sendall(d); pend[k] = b''
