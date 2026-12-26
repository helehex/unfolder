/* Randomised search for path lengths in graphs too large to enumerate.
 * Usage: witness FILE [seconds]
 * Every recorded (node, length) comes from an explicit path, so longest paths
 * are rigorous lower bounds. Gaps are then targeted, below length CUT. */
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#define N 4096
#define CUT 320
static int n, root, dist[N], deg[N], *adj[N], seen[N];
static char hit[N][N];
static unsigned long long s = 12345, steps, limit;
static int best;

static unsigned rnd(void) { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return s >> 11; }

static void walk(int v, int d, int bias) {
  hit[v][d] = 1;
  if (d > best) best = d;
  if (++steps > limit) return;
  int m = 0, c[64], key[64];
  for (int i = 0; i < deg[v]; i++) {
    int w = adj[v][i];
    if (seen[w]) continue;
    int k = rnd() & 1023;
    if (bias) { /* 1: fewest free neighbours first; 2: far from the root first */
      int f = 0;
      for (int j = 0; j < deg[w]; j++) f += !seen[adj[w][j]];
      k += (bias == 1 ? f : N - dist[w]) * 1024;
    }
    c[m] = w; key[m++] = k;
  }
  for (int i = 0; i < m; i++) {
    int b = i;
    for (int j = i + 1; j < m; j++) if (key[j] < key[b]) b = j;
    int w = c[b]; c[b] = c[i]; key[b] = key[i];
    seen[w] = 1;
    walk(w, d + 1, (bias && rnd() % 16 == 0) ? 0 : bias);
    seen[w] = 0;
    if (steps > limit) return;
  }
}

/* distance from a to b avoiding seen vertices, or -1 */
static int bfs(int from, int to) {
  static int q[N], D[N];
  for (int i = 0; i < n; i++) D[i] = -1;
  D[from] = 0; q[0] = from;
  for (int h = 0, t = 1; h < t; h++) {
    int u = q[h];
    if (u == to) return D[u];
    for (int j = 0; j < deg[u]; j++) {
      int w = adj[u][j];
      if (D[w] < 0 && !seen[w]) { D[w] = D[u] + 1; q[t++] = w; }
    }
  }
  return -1;
}

static int find(int v, int d, int to, int len) {
  if (v == to) { if (d == len) { hit[to][len] = 1; return 1; } return 0; }
  if (d >= len || ++steps > 200000) return 0;
  int m = 0, c[64];
  for (int i = 0; i < deg[v]; i++) if (!seen[adj[v][i]]) c[m++] = adj[v][i];
  while (m) {
    int i = rnd() % m, w = c[i];
    c[i] = c[--m];
    int k = bfs(w, to);
    if (k < 0 || d + 1 + k > len) continue;
    seen[w] = 1;
    int ok = find(w, d + 1, to, len);
    seen[w] = 0;
    if (ok) return 1;
    if (steps > 200000) return 0;
  }
  return 0;
}

int main(int argc, char **argv) {
  if (argc < 2) { fprintf(stderr, "usage: witness FILE [seconds]\n"); return 1; }
  int seconds = argc > 2 ? atoi(argv[2]) : 60;
  FILE *f = fopen(argv[1], "r");
  char tag[64];
  if (!f || fscanf(f, "%63s %d %d", tag, &n, &root) != 3 || n >= N) return 1;
  for (int i = 0; i < n; i++) {
    if (fscanf(f, "%d", &deg[i]) != 1 || deg[i] > 64) return 2;
    adj[i] = malloc(sizeof(int) * (deg[i] + 1));
    for (int j = 0; j < deg[i]; j++) if (fscanf(f, "%d", &adj[i][j]) != 1) return 2;
  }
  static int q[N];
  for (int i = 0; i < n; i++) dist[i] = -1;
  dist[root] = 0; q[0] = root;
  for (int h = 0, t = 1; h < t; h++)
    for (int j = 0; j < deg[q[h]]; j++) {
      int w = adj[q[h]][j];
      if (dist[w] < 0) { dist[w] = dist[q[h]] + 1; q[t++] = w; }
    }
  time_t t0 = time(NULL);
  for (long it = 0; time(NULL) - t0 < seconds; it++) {
    steps = 0; limit = it % 5 == 0 ? 2000000 : 100000;
    seen[root] = 1; walk(root, 0, it % 3); seen[root] = 0;
  }
  long targeted = 0, missing = 0, pairs = 0;
  for (int v = 0; v < n; v++) {
    int hi = -1;
    for (int d = 0; d < n; d++) if (hit[v][d]) hi = d;
    for (int d = dist[v]; d < hi && d < CUT; d += 2) {
      if (hit[v][d]) continue;
      targeted++;
      int ok = 0;
      for (int t = 0; t < 400 && !ok; t++) { steps = 0; seen[root] = 1; ok = find(root, 0, v, d); seen[root] = 0; }
      if (!ok) { missing++; printf("missing: node %d length %d\n", v, d); }
    }
    for (int d = 0; d < n; d++) pairs += hit[v][d];
  }
  printf("%s: nodes %d, longest path >= %d, (node,length) pairs %ld, gaps targeted %ld, unfilled below %d: %ld\n",
         tag, n, best, pairs, targeted, CUT, missing);
  return 0;
}
