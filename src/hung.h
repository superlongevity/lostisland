typedef struct { unsigned high, low; } Serial;
static BOOL frozen(int pid) {
    static int (*conn)(void); static _Bool (*stuck)(int, const Serial*); static int (*serial)(int, Serial*); static int ready;
    if (!ready) {
        ready = 1; void *any = (void*)-2; conn = (int (*)(void))dlsym(any, "CGSMainConnectionID"); if (!conn) conn = (int (*)(void))dlsym(any, "SLSMainConnectionID");
        stuck = (_Bool (*)(int, const Serial*))dlsym(any, "CGSEventIsAppUnresponsive"); if (!stuck) stuck = (_Bool (*)(int, const Serial*))dlsym(any, "SLSEventIsAppUnresponsive"); serial = (int (*)(int, Serial*))dlsym(any, "GetProcessForPID");
    }
    Serial s = { 0, 0 }; return conn && stuck && serial && serial(pid, &s) == 0 && stuck(conn(), &s);
}
