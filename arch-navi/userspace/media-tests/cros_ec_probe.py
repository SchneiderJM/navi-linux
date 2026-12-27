#!/usr/bin/env python3
import fcntl, struct, os
IOC=0xC014EC00
def xcmd(fd, version, command, out=b'', insize=0):
    n=max(len(out), insize)
    buf=bytearray(struct.pack('<IIIII',version,command,len(out),insize,0)+out+b'\0'*(n-len(out)))
    try:
        ret=fcntl.ioctl(fd, IOC, buf)
    except OSError as e:
        return None, None, str(e)
    ver,cmd,outsize,ins,result=struct.unpack_from('<IIIII',buf,0)
    return ret, result, bytes(buf[20:20+ins])
fd=os.open('/dev/cros_ec', os.O_RDWR)
try:
    for s in range(8):
        r,res,data=xcmd(fd,1,0x002B,bytes([1,s]),8)
        print(f'INFO sensor={s} ret={r} result={res} data={data[:8].hex() if isinstance(data,bytes) else data}')
    # DUMP max 3 sensors: expect 1+1+3*? use 64
    r,res,data=xcmd(fd,1,0x002B,bytes([0,3]),64)
    print(f'DUMP ret={r} result={res} data={data[:64].hex() if isinstance(data,bytes) else data}')
finally:
    os.close(fd)
