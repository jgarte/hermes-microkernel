#include <stddef.h>
#include <string.h>

void *
memset(void *dest, int c, size_t n)
{
	unsigned char *s = dest;
	for (; n; n--, s++) *s = c;
	return dest;
}

void *
memcpy(void *dest, const void *src, size_t n)
{
	unsigned char *d = dest;
	const unsigned char *s = src;
	for (; n; n--) *d++ = *s++;
	return dest;
}

int
memcmp(const void *s1, const void *s2, size_t n)
{
	const unsigned char *b1 = s1;
	const unsigned char *b2 = s2;
	for (size_t i = 0; i < n; ++i) {
		if (b1[i] < b2[i]) {
			return -1;
		} else if (b1[i] > b2[i]) {
			return 1;
		}
	}
	return 0;
}

size_t
strlen(const char *s)
{
	size_t n = 0;
	while (*s) {
		++n;
		++s;
	}
	return n;
}
