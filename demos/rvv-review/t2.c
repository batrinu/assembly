#include <stdint.h>
#include <stdlib.h>
#include <string.h>
void triple_positive(int32_t*,const int32_t*,size_t);
int main(void){ for(size_t n=0;n<70;n++){ int32_t*s=malloc(4*(n+8)),*d=malloc(4*(n+8)),*w=malloc(4*n+4);
 for(size_t i=0;i<n+8;i++){s[i]=(int)(i*7%11)-5;d[i]=0x5a5a5a5a;}
 for(size_t i=0;i<n;i++)w[i]=s[i]>0?3*s[i]:s[i];
 triple_positive(d,s,n); for(size_t i=0;i<n;i++)if(d[i]!=w[i])return 1+n;
 for(size_t i=n;i<n+8;i++)if(d[i]!=0x5a5a5a5a)return 100;}
 return 0;}
