#ifndef PB_FS_H
#define PB_FS_H

#include <stddef.h>

// Small portable filesystem helpers (POSIX and Windows/MSVC).

typedef enum { PB_PATH_NONE = 0, PB_PATH_FILE = 1, PB_PATH_DIR = 2 } PbPathType;

PbPathType pb_path_type(const char* path);

// Change signature of a file: modification time in the finest resolution the
// platform offers, plus its size. Returns 0 if the file does not exist.
int pb_file_signature(const char* path, long long* mtime, long long* size);

// Create a directory and its missing parents (like `mkdir -p`).
// Returns 1 on success (also when it already exists), 0 and a message otherwise.
int pb_make_dir(const char* path, char* err, size_t err_len);

#endif // PB_FS_H
