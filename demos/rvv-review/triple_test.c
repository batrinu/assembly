#include <stdint.h>
#include <stddef.h>
void triple_positive(int32_t *dst, const int32_t *src, size_t n);
int main(void)
{
    static const int32_t src[8] = { 1, -2, 3, 0, 5, -6, 7, 8 };
    static const int32_t want[8] = { 3, -2, 9, 0, 15, -6, 21, 24 };
    int32_t dst[8];
    triple_positive(dst, src, 8);
    for (int i = 0; i < 8; i++) if (dst[i] != want[i]) return 1;
    return 0;
}
