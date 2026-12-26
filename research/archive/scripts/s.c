#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#define N 1300
int n,root,dist[N],deg[N],*adj[N],seen[N]; static char hit[N][N]; static unsigned long long s=12345,steps,limit; int best;
static inline unsigned rnd(){s^=s<<13;s^=s>>7;s^=s<<17;return s>>11;}
static void go(int v,int d,int bias){
  hit[v][d]=1; if(d>best)best=d; if(++steps>limit)return;
  int m=0,c[64],key[64];
  for(int i=0;i<deg[v];i++){int w=adj[v][i]; if(seen[w])continue; int k=rnd()&1023;
    if(bias){int f=0;for(int j=0;j<deg[w];j++)f+=!seen[adj[w][j]]; k=(bias==1? f*1024:(64-dist[w])*1024)+ (k);} c[m]=w;key[m]=k;m++;}
  for(int i=0;i<m;i++){int b=i;for(int j=i+1;j<m;j++)if(key[j]<key[b])b=j; int w=c[b];c[b]=c[i];key[b]=key[i];
    seen[w]=1;go(w,d+1,(bias && rnd()%16==0)?0:bias);seen[w]=0; if(steps>limit)return;}
}
int main(){FILE*f=fopen("g6.txt","r"); if(fscanf(f,"%d %d",&n,&root)!=2)return 1;
  for(int i=0;i<n;i++){if(fscanf(f,"%d %d",&dist[i],&deg[i])!=2||deg[i]>64)return 2; adj[i]=malloc(sizeof(int)*deg[i]); for(int j=0;j<deg[i];j++)if(fscanf(f,"%d",&adj[i][j])!=1)return 3;}
  time_t t0=time(NULL); long it=0;
  while(time(NULL)-t0<240){steps=0;limit=(it%5==0)?2000000:100000; seen[root]=1; go(root,0,it%3); it++;}
  int gapn=0,holes=0,filled=0,maxd=0; 
  for(int v=0;v<n;v++){int lo=-1,hi=-1,h=0;for(int d=0;d<N;d++)if(hit[v][d]){if(lo<0)lo=d;hi=d;}
    if(lo<0){printf("unreached %d\n",v);continue;} for(int d=lo;d<=hi;d+=2){if(!hit[v][d])h++;else filled++;} holes+=h;gapn+=h>0; if(lo!=dist[v])printf("min!=dist %d\n",v); if(hi>maxd)maxd=hi;}
  printf("restarts %ld nodes_with_holes %d holes %d filled %d longest %d\n",it,gapn,holes,filled,maxd);}
