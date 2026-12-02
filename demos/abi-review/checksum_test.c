#include <stdint.h>
#include <stddef.h>
uint64_t checksum(const uint32_t *v, size_t n, uint64_t (*mix)(uint64_t));
static uint64_t triple(uint64_t x) { return x * 3; }
int main(void)
{
    static const uint32_t v[4] = { 10, 20, 30, 40 };
    return checksum(v, 4, triple) == 304 ? 0 : 1;   /* (100 * 3) + 4 */
}
