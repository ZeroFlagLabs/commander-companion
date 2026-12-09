// Small native PTY bridge: private input FIFO and log, no network of its own.
#include <util.h>
#include <unistd.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <time.h>

static volatile sig_atomic_t stopping = 0;
static void interrupted(int signo) { stopping = signo; }
static int write_all(int fd, const char *p, size_t len) {
    while (len) {
        ssize_t n = write(fd, p, len);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) return -1;
        p += n; len -= (size_t)n;
    }
    return 0;
}
int main(int argc, char **argv) {
    if (argc < 3) return 64;
    umask(077);
    if (chdir(argv[1]) != 0) { perror("working directory"); return 65; }
    int input = open("terminal.input", O_RDWR | O_NONBLOCK | O_NOFOLLOW);
    if (input < 0) { perror("input FIFO"); return 66; }
    struct stat sb;
    if (fstat(input, &sb) != 0 || !S_ISFIFO(sb.st_mode) || sb.st_uid != getuid()) { close(input); return 67; }
    int log = open("terminal.log", O_WRONLY | O_CREAT | O_APPEND | O_NOFOLLOW, 0600);
    if (log < 0 || fstat(log, &sb) != 0 || !S_ISREG(sb.st_mode) || sb.st_uid != getuid()) {
        perror("terminal log"); close(input); if (log >= 0) close(log); return 68;
    }
    if (fchmod(log, 0600) != 0) { close(log); close(input); return 68; }
    struct winsize size = { .ws_row = 35, .ws_col = 100 };
    int master = -1;
    pid_t child = forkpty(&master, NULL, NULL, &size);
    if (child < 0) { perror("forkpty"); close(log); close(input); return 69; }
    if (child == 0) {
        close(input); close(log);
        setenv("TERM", "xterm-256color", 1);
        execvp(argv[2], &argv[2]);
        perror("exec"); _exit(127);
    }
    struct sigaction sa;
    memset(&sa, 0, sizeof(sa)); sa.sa_handler = interrupted; sigemptyset(&sa.sa_mask);
    sigaction(SIGTERM, &sa, NULL); sigaction(SIGINT, &sa, NULL); sigaction(SIGHUP, &sa, NULL);
    signal(SIGPIPE, SIG_IGN);
    struct pollfd fds[2] = {{master, POLLIN, 0}, {input, POLLIN, 0}};
    char buf[8192]; int status = 0, sent = 0, ended = 0; time_t deadline = 0;
    while (!ended) {
        if (stopping && !sent) { kill(-child, SIGINT); sent = 1; deadline = time(NULL) + 5; }
        if (sent && time(NULL) >= deadline) { kill(-child, SIGKILL); }
        int rc = poll(fds, 2, 250);
        if (rc < 0 && errno != EINTR) { kill(-child, SIGTERM); break; }
        if (rc > 0) {
            if (fds[0].revents & (POLLIN | POLLHUP | POLLERR)) {
                ssize_t n = read(master, buf, sizeof(buf));
                if (n > 0) {
                    // Cap current log size; retain the newest output after truncation.
                    off_t end = lseek(log, 0, SEEK_END);
                    if (end > 8*1024*1024) { ftruncate(log, 0); }
                    if (write_all(log, buf, (size_t)n) != 0) { kill(-child, SIGTERM); break; }
                } else if (n == 0 || (errno != EINTR && errno != EAGAIN)) {
                    fds[0].fd = -1;
                }
            }
            if (!stopping && fds[1].revents & POLLIN && fds[0].fd >= 0) {
                ssize_t n = read(input, buf, sizeof(buf));
                if (n > 0 && write_all(master, buf, (size_t)n) != 0) { kill(-child, SIGTERM); break; }
            }
        }
        pid_t w = waitpid(child, &status, WNOHANG);
        if (w == child) ended = 1;
        else if (w < 0 && errno != EINTR) { status = 1 << 8; ended = 1; }
    }
    close(master); close(input); close(log);
    if (!ended) {
        kill(-child, SIGKILL);
        while (waitpid(child, &status, 0) < 0 && errno == EINTR) {}
    }
    return stopping ? 0 : WIFEXITED(status) ? WEXITSTATUS(status) : WIFSIGNALED(status) ? 128+WTERMSIG(status) : 1;
}
