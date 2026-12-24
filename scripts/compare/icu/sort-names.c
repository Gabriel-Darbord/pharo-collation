/*
 * Measures how long ICU takes to sort a list of names, beside the numbers of
 * the class CollationBenchmark. Reads one name on each line, in UTF-8.
 *
 *   sort-names <locale> < names.txt
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "unicode/ucol.h"
#include "unicode/ustring.h"

typedef struct { UChar *text; int32_t length; uint8_t *key; } Name;

static UCollator *collator;

static int compareNames(const void *a, const void *b) {
	const Name *x = a, *y = b;
	return ucol_strcoll(collator, x->text, x->length, y->text, y->length);
}

static int compareKeys(const void *a, const void *b) {
	return strcmp((const char *) ((const Name *) a)->key, (const char *) ((const Name *) b)->key);
}

static double now(void) {
	struct timespec time;
	clock_gettime(CLOCK_MONOTONIC, &time);
	return time.tv_sec * 1000.0 + time.tv_nsec / 1000000.0;
}

int main(int argc, char **argv) {
	static char line[4096];
	UErrorCode status = U_ZERO_ERROR;
	Name *names = NULL, *copy;
	int32_t count = 0, capacity = 0;
	double comparing = 1e9, keys = 1e9;
	if (argc != 2 || !(collator = ucol_open(argv[1], &status)) || U_FAILURE(status)) {
		fprintf(stderr, "usage: sort-names <locale> < names.txt\n");
		return 1;
	}
	while (fgets(line, sizeof line, stdin)) {
		UChar text[4096];
		int32_t length;
		line[strcspn(line, "\n")] = 0;
		u_strFromUTF8(text, 4096, &length, line, -1, &status);
		if (count == capacity) names = realloc(names, (capacity = capacity * 2 + 1000) * sizeof(Name));
		names[count].text = malloc(length * sizeof(UChar) + 1);
		memcpy(names[count].text, text, length * sizeof(UChar));
		names[count++].length = length;
	}
	copy = malloc(count * sizeof(Name));
	for (int run = 0; run < 5; run++) {
		memcpy(copy, names, count * sizeof(Name));
		double start = now();
		qsort(copy, count, sizeof(Name), compareNames);
		double time = now() - start;
		if (time < comparing) comparing = time;
		memcpy(copy, names, count * sizeof(Name));
		start = now();
		for (int32_t i = 0; i < count; i++) {
			int32_t size = ucol_getSortKey(collator, copy[i].text, copy[i].length, NULL, 0);
			copy[i].key = malloc(size);
			ucol_getSortKey(collator, copy[i].text, copy[i].length, copy[i].key, size);
		}
		qsort(copy, count, sizeof(Name), compareKeys);
		time = now() - start;
		if (time < keys) keys = time;
		for (int32_t i = 0; i < count; i++) free(copy[i].key);
	}
	printf("%d names, %s: %.0f ms comparing, %.0f ms with keys\n", count, argv[1], comparing, keys);
	return 0;
}
