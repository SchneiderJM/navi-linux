#!/usr/bin/env python3
import fcntl, struct, os, time
IOC=0xC014EC00
def xcmd(fd, version, command, out=b'', insize=0):
    n=max(len(out), insize)
    buf=bytearray(struct.pack('<IIIII',version,command,len(out),insize,0)+out+b'\0'*(n-len(out)))
    try:
        ret=fcntl.ioctl(fd, IOC, buf)
    except OSError as e:
        return None,None,str(e)
    ver,cmd,outsize,ins,result=struct.unpack_from('<IIIII',buf,0)
    return ret,result,bytes(buf[20:20+ins])
fd=os.open('/dev/cros_ec', os.O_RDWR)
try:
    for s in (0,1):
        for attempt in range(2):
            r,res,data=xcmd(fd,1,0x002B,bytes([6,s]),16)  # MOTIONSENSE_CMD_DATA
            print(f'DATA sensor={s} #{attempt} ret={r} result={res} raw={data.hex() if isinstance(data,bytes) else data}')
            time.sleep(0.1)
    # sensor ODR read
    for s in (0,1):
        r,res,data=xcmd(fd,1,0x002B,bytes([3,s,0,0,0,0xff,0xff,0xff,0x7f]),16)
        print(f'ODR sensor={s} ret={r} result={res} raw={data.hex() if isinstance(data,bytes) else data}')
finally:
    os.close(fd)
