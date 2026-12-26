/* Exhaustive: for each (graph, root) in FILE, enumerate all paths and report
 * nodes whose path lengths have gaps. Usage: gapfree FILE [v]  (v: per pair)
 * Limit: under 1024 nodes; gives up after 2e10 steps per pair. */
#include <stdio.h>
#include <string.h>
#include <stdint.h>
#define N 1024
int n,r,deg[N],adj[N][N],seen[N]; uint64_t hit[N][17]; long steps,budget=20000000000L; int over;
void go(int v,int d){ if(++steps>budget){over=1;return;} hit[v][d>>6]|=1ULL<<(d&63);
 for(int i=0;i<deg[v];i++){int w=adj[v][i]; if(!seen[w]){seen[w]=1;go(w,d+1);seen[w]=0; if(over)return;}}}
int main(int c,char**argv){FILE*f=fopen(argv[1],"r");char tag[64];long tot=0,bad=0,ov=0,maxn=0;
 while(fscanf(f,"%63s %d %d",tag,&n,&r)==3){ if(n>=N){printf("too big %d\n",n);return 1;} for(int i=0;i<n;i++){if(fscanf(f,"%d",&deg[i])!=1)return 1;for(int j=0;j<deg[i];j++)if(fscanf(f,"%d",&adj[i][j])!=1)return 1;}
  memset(hit,0,sizeof hit);steps=0;over=0;seen[r]=1;go(r,0);seen[r]=0; memset(seen,0,sizeof seen); if(over){ov++;continue;}
  int gaps=0,L=0; for(int v=0;v<n;v++){int lo=-1,hi=-1,cnt=0;for(int d=0;d<n;d++)if(hit[v][d>>6]>>(d&63)&1){if(lo<0)lo=d;hi=d;cnt++;} if(hi>L)L=hi; if(lo>=0&&cnt!=(hi-lo)/2+1)gaps++;}
  tot++; bad+=gaps>0; if(n>maxn)maxn=n; if(c>2)printf("%s n=%d longest=%d gapnodes=%d paths=%ld\n",tag,n,L,gaps,steps);
 }
 printf("pairs checked %ld with gaps %ld over budget %ld max nodes %ld\n",tot,bad,ov,maxn);}
