#!/usr/bin/env python3
import fcntl, struct, os
IOC=0xC014EC00
EC_CMD_GET_CMD_VERSIONS=0x0008
EC_CMD_GET_FEATURES=0x000D
EC_CMD_CHARGE_CONTROL=0x0096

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
    r,res,data=xcmd(fd,0,EC_CMD_GET_FEATURES,insize=8)
    print(f'GET_FEATURES ret={r} result={res} data={data.hex() if isinstance(data,bytes) else data}')
    if isinstance(data,bytes) and len(data)>=8:
        f0,f1=struct.unpack_from('<II',data,0)
        print(f'  flags0=0x{f0:08x} flags1=0x{f1:08x} CHARGER(16)={(f0>>16)&1} BATTERY(17)={(f0>>17)&1} SMART_BATTERY(18)={(f0>>18)&1}')
    r,res,data=xcmd(fd,0,EC_CMD_GET_CMD_VERSIONS,bytes([EC_CMD_CHARGE_CONTROL]),4)
    print(f'GET_CMD_VERSIONS(0x96) ret={r} result={res} data={data.hex() if isinstance(data,bytes) else data}')
    mask=None
    if isinstance(data,bytes) and len(data)>=4:
        mask=struct.unpack_from('<I',data,0)[0]
        print(f'  version_mask=0x{mask:x} v1={bool(mask & (1<<1))} v2={bool(mask & (1<<2))} v3={bool(mask & (1<<3))} (EC_VER_MASK(v)=BIT(v))')
    if mask:
        ver = 3 if (mask & (1<<3)) else 2 if (mask & (1<<2)) else 1
        print(f'Testing CHARGE_CONTROL GET with version={ver}')
        req=struct.pack('<IBBbb',0,1,0,0,0)
        r,res,data=xcmd(fd,ver,EC_CMD_CHARGE_CONTROL,req,8)
        print(f'CHARGE_CONTROL GET v{ver} ret={r} result={res} data={data.hex() if isinstance(data,bytes) else data}')
        if isinstance(data,bytes) and len(data)>=6:
            mode,lower,upper,flags,reserved=struct.unpack_from('<IbbBB',data,0)
            print(f'  mode={mode} sustain lower={lower} upper={upper} flags=0x{flags:x} reserved={reserved}')
finally:
    os.close(fd)
