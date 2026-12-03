/*
 * Copyright (c) 2026 DBVM (dbvm.com)
 * SPDX-License-Identifier: AGPL-3.0-or-later
 *
 * Check whether a file is locked and report the owning process where the
 * platform provides it.
 *
 * Exit codes:
 *   0 - no conflicting lock (or the file does not exist)
 *   1 - the file is locked
 *   2 - the lock state could not be determined
 */

#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#include <windows.h>
#else
#include <fcntl.h>
#include <unistd.h>
#endif

int main(int argc, char **argv)
{
#ifdef _WIN32
    HANDLE hFile;
    OVERLAPPED ov;
    DWORD err;
    DWORD lockErr;
#else
    int fd;
    struct flock fl;
#endif

    if (argc != 2) {
        fprintf(stderr, "Usage: %s <file>\n", argv[0]);
        return 2;
    }

#ifdef _WIN32
    hFile = CreateFileA(argv[1],
                        GENERIC_READ | GENERIC_WRITE,
                        FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                        NULL,
                        OPEN_EXISTING,
                        FILE_ATTRIBUTE_NORMAL,
                        NULL);
    if (hFile == INVALID_HANDLE_VALUE) {
        err = GetLastError();
        if (err == ERROR_FILE_NOT_FOUND || err == ERROR_PATH_NOT_FOUND) {
            return 0;
        }
        if (err == ERROR_SHARING_VIOLATION) {
            printf("LOCKED pid=unknown type=SHARE_DENIED\n");
            return 1;
        }

        hFile = CreateFileA(argv[1],
                            GENERIC_READ,
                            FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                            NULL,
                            OPEN_EXISTING,
                            FILE_ATTRIBUTE_NORMAL,
                            NULL);
        if (hFile == INVALID_HANDLE_VALUE) {
            fprintf(stderr, "CreateFile failed: error %lu\n", GetLastError());
            return 2;
        }
    }

    memset(&ov, 0, sizeof(ov));
    if (LockFileEx(hFile,
                   LOCKFILE_EXCLUSIVE_LOCK | LOCKFILE_FAIL_IMMEDIATELY,
                   0, 1, 0, &ov)) {
        UnlockFileEx(hFile, 0, 1, 0, &ov);
        CloseHandle(hFile);
        return 0;
    }

    lockErr = GetLastError();
    CloseHandle(hFile);

    if (lockErr == ERROR_LOCK_VIOLATION) {
        printf("LOCKED pid=unknown type=WRITE\n");
        return 1;
    }

    fprintf(stderr, "LockFileEx failed: error %lu\n", lockErr);
    return 2;
#else
    fd = open(argv[1], O_RDWR);
    if (fd == -1) {
        if (errno == ENOENT) {
            return 0;
        }

        fd = open(argv[1], O_RDONLY);
        if (fd == -1) {
            perror("open");
            return 2;
        }
    }

    memset(&fl, 0, sizeof(fl));
    fl.l_type = F_WRLCK;
    fl.l_whence = SEEK_SET;
    fl.l_start = 0;
    fl.l_len = 0;

    if (fcntl(fd, F_GETLK, &fl) == -1) {
        perror("fcntl");
        close(fd);
        return 2;
    }

    close(fd);

    if (fl.l_type == F_UNLCK) {
        return 0;
    }

    printf("LOCKED pid=%ld type=%s\n",
           (long)fl.l_pid,
           fl.l_type == F_RDLCK ? "READ" : "WRITE");
    return 1;
#endif
}
