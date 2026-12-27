#!/usr/bin/env python3
import fcntl, struct, os, sys
IOC=0xC014EC00
EC_CMD_CHARGE_CONTROL=0x0096

def xcmd(fd, version, command, out=b'', insize=0):
    n=max(len(out), insize)
    buf=bytearray(struct.pack('<IIIII',version,command,len(out),insize,0)+out+b'\0'*(n-len(out)))
    ret=fcntl.ioctl(fd, IOC, buf)
    ver,cmd,outsize,ins,result=struct.unpack_from('<IIIII',buf,0)
    return ret, result, bytes(buf[20:20+ins])

def get(fd):
    r,res,data=xcmd(fd,3,EC_CMD_CHARGE_CONTROL,struct.pack('<IBBbb',0,1,0,0,0),8)
    if res!=0 or len(data)<8:
        raise RuntimeError(f'GET failed ret={r} result={res} data={data.hex()}')
    mode,lower,upper,flags,reserved=struct.unpack_from('<IbbBB',data,0)
    return mode,lower,upper,flags,reserved

def set_sustain(fd, lower, upper, mode=0):
    if not (0 <= lower <= upper <= 100):
        raise ValueError('need 0 <= lower <= upper <= 100')
    req=struct.pack('<IBBbb',mode,0,0,lower,upper)
    r,res,data=xcmd(fd,3,EC_CMD_CHARGE_CONTROL,req,0)
    if res!=0:
        raise RuntimeError(f'SET failed ret={r} result={res}')

def main():
    if len(sys.argv) < 2:
        print('usage: ec_charge_control.py get | set LOWER UPPER [MODE]'); return 2
    fd=os.open('/dev/cros_ec', os.O_RDWR)
    try:
        if sys.argv[1]=='get':
            print('mode=%d lower=%d upper=%d flags=0x%x reserved=%d' % get(fd))
        elif sys.argv[1]=='set':
            lower=int(sys.argv[2]); upper=int(sys.argv[3]); mode=int(sys.argv[4]) if len(sys.argv)>4 else 0
            set_sustain(fd, lower, upper, mode)
            print('set %d/%d mode=%d -> %s' % (lower, upper, mode, 'mode=%d lower=%d upper=%d flags=0x%x reserved=%d' % get(fd)))
        else:
            print('unknown command'); return 2
    finally:
        os.close(fd)
    return 0
if __name__=='__main__':
    sys.exit(main())
