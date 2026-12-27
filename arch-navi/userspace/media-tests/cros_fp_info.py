#!/usr/bin/env python3
import fcntl, struct, os
IOC=0xC014EC00
def xcmd(fd, version, command, out=b'', insize=0):
    n=max(len(out),insize)
    buf=bytearray(struct.pack('<IIIII',version,command,len(out),insize,0)+out+b'\0'*(n-len(out)))
    try:
        ret=fcntl.ioctl(fd,IOC,buf)
    except OSError as e:
        return None,None,str(e)
    ver,cmd,outsize,ins,res=struct.unpack_from('<IIIII',buf,0)
    return ret,res,bytes(buf[20:20+ins])
fd=os.open('/dev/cros_fp', os.O_RDWR)
try:
    for v in (0,1,2):
        r,res,data=xcmd(fd,v,0x0403,b'',64)
        print(f'FP_INFO v={v} ret={r} result={res} data={data.hex() if isinstance(data,bytes) else data}')
        if isinstance(data,bytes) and r and len(data)>=40:
            vals=struct.unpack_from('<IIIIIIHHHHIHHII', data, 0)
            print(' decoded:', vals)
            break
    # FP_MODE get (0x0402): maybe struct params fp_mode mode = FP_MODE_DONT_CARE (0xffff?) inspect constant
    for m in (0xffffffff,0xffff,0):
        r,res,data=xcmd(fd,0,0x0402,struct.pack('<I',m),8)
        print(f'FP_MODE req={m:#x} ret={r} result={res} data={data.hex() if isinstance(data,bytes) else data}')
finally:
    os.close(fd)
