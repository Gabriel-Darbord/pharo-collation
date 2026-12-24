/*
 * Says where ICU finds the rules of each language, to compare its choice with
 * that of this library. It takes the languages that ICU knows, then those of
 * the command line.
 *
 * Each line has a locale, the place of its usual rules, and "kind=place" for
 * each kind of order whose rules are elsewhere. A place is a locale of ICU,
 * such as de@collation=phonebook. The place "root" has no rules.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "unicode/ucol.h"
#include "unicode/uloc.h"

static const char *kinds[] = {
	"phonebook", "traditional", "search", "searchjl", "stroke", "standard", "pinyin", "zhuyin",
	"unihan", "compat", "dictionary", "emoji" };

static void placeOf(const char *locale, const char *kind, char *place) {
	UErrorCode status = U_ZERO_ERROR;
	char name[300];
	snprintf(name, sizeof name, *kind ? "%s@collation=%s" : "%s", locale, kind);
	UCollator *collator = ucol_open(name, &status);
	const char *actual = ucol_getLocaleByType(collator, ULOC_ACTUAL_LOCALE, &status);
	if (U_FAILURE(status)) {
		fprintf(stderr, "%s: %s\n", name, u_errorName(status));
		exit(1);
	}
	snprintf(place, 300, "%s", actual ? actual : "root");
	ucol_close(collator);
}

static void describe(const char *locale) {
	char usual[300], place[300];
	placeOf(locale, "", usual);
	printf("%s %s", locale, usual);
	for (size_t i = 0; i < sizeof kinds / sizeof *kinds; i++) {
		placeOf(locale, kinds[i], place);
		if (strcmp(place, usual)) printf(" %s=%s", kinds[i], place);
	}
	printf("\n");
}

int main(int argc, char **argv) {
	for (int i = 0; i < uloc_countAvailable(); i++) describe(uloc_getAvailable(i));
	for (int i = 1; i < argc; i++) describe(argv[i]);
	return 0;
}
