/*
 * Sorts lists of strings with ICU, to compare its order with that of this
 * library. Reads lists on the standard input and writes them on the standard
 * output, sorted.
 *
 * A list begins with a line "@<name>|<source>|<options>". The source is a
 * locale of ICU, such as de@collation=phonebook, or "rules:" and the path of a
 * file of rules in UTF-8. The options are pairs "name=value" separated by ";".
 * Each line after it is a string: its code points in hexadecimal.
 *
 * In the output, each string follows the level at which it differs from the
 * string before it: 1 primary, 2 secondary, 3 tertiary, 4 quaternary,
 * 5 identical, 0 no difference. The first string of a list has 0.
 *
 * The order is that of the sort keys of ICU, not that of ucol_strcoll. In ICU
 * 79.1 the two disagree for some strings with contractions and several marks,
 * for example "d\u017E\u0331" and "d\u017D\u0304y" in Croatian.
 *
 * The key is that of the canonical decomposition of a string (NFD). ICU 79.1
 * gives other keys to a few strings and to their decompositions, where a
 * contraction can skip a mark: "\u01A0\u0302" in Vietnamese is one. UTS #10
 * begins with the decomposition, so the two have to be equal. The number of
 * these strings goes to the standard error.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "unicode/ucol.h"
#include "unicode/ulocdata.h"
#include "unicode/unorm2.h"
#include "unicode/uscript.h"
#include "unicode/ustring.h"
#include "unicode/utf16.h"

typedef struct { UChar *text; int32_t length; uint8_t *keys[5]; } Item;

static const UColAttributeValue strengths[] = {
	UCOL_PRIMARY, UCOL_SECONDARY, UCOL_TERTIARY, UCOL_QUATERNARY, UCOL_IDENTICAL };
static UCollator *collator;
static UCollator *byLevel[5];
static int levels;
static Item *items;
static int32_t count, capacity, unequal;
static char header[4096];

static void check(UErrorCode status, const char *what) {
	if (U_SUCCESS(status)) return;
	fprintf(stderr, "%s: %s in %s\n", what, u_errorName(status), header);
	exit(1);
}

static UCollator *openRules(const char *path) {
	UErrorCode status = U_ZERO_ERROR;
	UParseError place;
	FILE *file = fopen(path, "rb");
	if (!file) { perror(path); exit(1); }
	fseek(file, 0, SEEK_END);
	long size = ftell(file);
	rewind(file);
	char *bytes = malloc(size + 1);
	size = fread(bytes, 1, size, file);
	fclose(file);
	UChar *rules = malloc((size + 1) * sizeof(UChar));
	int32_t length;
	u_strFromUTF8(rules, size + 1, &length, bytes, size, &status);
	check(status, path);
	UCollator *result = ucol_openRules(rules, length, UCOL_DEFAULT, UCOL_DEFAULT_STRENGTH, &place, &status);
	if (U_FAILURE(status)) fprintf(stderr, "offset %d\n", place.offset);
	check(status, path);
	free(bytes);
	free(rules);
	return result;
}

static UColReorderCode reorderCode(const char *name) {
	static const struct { const char *name; int32_t code; } groups[] = {
		{ "space", UCOL_REORDER_CODE_SPACE }, { "punct", UCOL_REORDER_CODE_PUNCTUATION },
		{ "symbol", UCOL_REORDER_CODE_SYMBOL }, { "currency", UCOL_REORDER_CODE_CURRENCY },
		{ "digit", UCOL_REORDER_CODE_DIGIT }, { "others", UCOL_REORDER_CODE_OTHERS } };
	for (int i = 0; i < 6; i++)
		if (!strcmp(groups[i].name, name)) return groups[i].code;
	return u_getPropertyValueEnum(UCHAR_SCRIPT, name);
}

static void setOption(UCollator *target, const char *name, char *value) {
	UErrorCode status = U_ZERO_ERROR;
	if (!strcmp(name, "strength")) {
		ucol_setStrength(target, !strcmp(value, "identical") ? UCOL_IDENTICAL : strengths[atoi(value) - 1]);
	} else if (!strcmp(name, "alternate")) {
		ucol_setAttribute(target, UCOL_ALTERNATE_HANDLING,
			!strcmp(value, "shifted") ? UCOL_SHIFTED : UCOL_NON_IGNORABLE, &status);
	} else if (!strcmp(name, "maxVariable")) {
		ucol_setMaxVariable(target, reorderCode(value), &status);
	} else if (!strcmp(name, "caseFirst")) {
		ucol_setAttribute(target, UCOL_CASE_FIRST,
			!strcmp(value, "upper") ? UCOL_UPPER_FIRST : !strcmp(value, "lower") ? UCOL_LOWER_FIRST : UCOL_OFF, &status);
	} else if (!strcmp(name, "caseLevel")) {
		ucol_setAttribute(target, UCOL_CASE_LEVEL, !strcmp(value, "on") ? UCOL_ON : UCOL_OFF, &status);
	} else if (!strcmp(name, "backwards")) {
		ucol_setAttribute(target, UCOL_FRENCH_COLLATION, !strcmp(value, "on") ? UCOL_ON : UCOL_OFF, &status);
	} else if (!strcmp(name, "numeric")) {
		ucol_setAttribute(target, UCOL_NUMERIC_COLLATION, !strcmp(value, "on") ? UCOL_ON : UCOL_OFF, &status);
	} else if (!strcmp(name, "reorder")) {
		int32_t codes[200], length = 0;
		char *rest;
		for (char *code = strtok_r(value, " ", &rest); code; code = strtok_r(NULL, " ", &rest))
			codes[length++] = reorderCode(code);
		ucol_setReorderCodes(target, codes, length, &status);
	} else {
		status = U_ILLEGAL_ARGUMENT_ERROR;
	}
	check(status, name);
}

static void openList(void) {
	UErrorCode status = U_ZERO_ERROR;
	char copy[4096];
	strcpy(copy, header);
	char *source = strchr(copy, '|') + 1;
	char *options = strchr(source, '|');
	*options++ = 0;
	if (!strncmp(source, "rules:", 6)) {
		collator = openRules(source + 6);
	} else {
		collator = ucol_open(source, &status);
		check(status, source);
		/* Right for a language whose file has no rules. For another one, ICU does
		   not have the kind, and would sort in another order in silence. */
		if (status == U_USING_DEFAULT_WARNING && strcmp(source, "root"))
			fprintf(stderr, "%s has the root order in ICU\n", source);
	}
	status = U_ZERO_ERROR;
	ucol_setAttribute(collator, UCOL_NORMALIZATION_MODE, UCOL_ON, &status);
	char *rest;
	for (char *option = strtok_r(options, ";", &rest); option; option = strtok_r(NULL, ";", &rest)) {
		char *value = strchr(option, '=');
		*value++ = 0;
		setOption(collator, option, value);
	}
	check(status, "options");
	UCollationStrength strength = ucol_getStrength(collator);
	for (levels = 0; levels < 5; levels++) {
		byLevel[levels] = ucol_clone(collator, &status);
		check(status, "clone");
		ucol_setStrength(byLevel[levels], strengths[levels]);
		if (strengths[levels] == strength) { levels++; break; }
	}
}

static uint8_t *keyOfText(const UChar *text, int32_t length, const UCollator *level) {
	int32_t size = ucol_getSortKey(level, text, length, NULL, 0);
	uint8_t *key = malloc(size);
	ucol_getSortKey(level, text, length, key, size);
	return key;
}

static uint8_t *keyOf(const Item *item, const UCollator *level) {
	static UChar decomposed[8192];
	UErrorCode status = U_ZERO_ERROR;
	int32_t length = unorm2_normalize(unorm2_getNFDInstance(&status), item->text, item->length, decomposed, 8192, &status);
	check(status, "decomposition");
	uint8_t *key = keyOfText(decomposed, length, level);
	if (level == byLevel[levels - 1]) {
		uint8_t *other = keyOfText(item->text, item->length, level);
		if (strcmp((char *) key, (char *) other)) unequal++;
		free(other);
	}
	return key;
}

static int compareItems(const void *a, const void *b) {
	const Item *x = a, *y = b;
	int order = strcmp((char *) x->keys[levels - 1], (char *) y->keys[levels - 1]);
	/* The order of equal strings is that of their code units, to be stable. */
	return order ? order : u_strCompare(x->text, x->length, y->text, y->length, 1);
}

static void closeList(void) {
	if (!collator) return;
	for (int32_t i = 0; i < count; i++)
		for (int j = 0; j < levels; j++) items[i].keys[j] = keyOf(&items[i], byLevel[j]);
	qsort(items, count, sizeof(Item), compareItems);
	printf("%s\n", header);
	for (int32_t i = 0; i < count; i++) {
		int level = 0;
		if (i > 0)
			for (int j = 0; j < levels && !level; j++)
				if (strcmp((char *) items[i - 1].keys[j], (char *) items[i].keys[j])) level = j + 1;
		printf("%d", level);
		for (int32_t k = 0; k < items[i].length;) {
			UChar32 c;
			U16_NEXT(items[i].text, k, items[i].length, c);
			printf(" %04X", c);
		}
		printf("\n");
	}
	for (int32_t i = 0; i < count; i++) {
		free(items[i].text);
		for (int j = 0; j < levels; j++) free(items[i].keys[j]);
	}
	for (int i = 0; i < levels; i++) ucol_close(byLevel[i]);
	ucol_close(collator);
	collator = NULL;
	count = 0;
}

static void addItem(char *line) {
	UChar text[1024];
	int32_t length = 0;
	char *rest;
	for (char *code = strtok_r(line, " ", &rest); code; code = strtok_r(NULL, " ", &rest)) {
		UChar32 c = strtol(code, NULL, 16);
		U16_APPEND_UNSAFE(text, length, c);
	}
	if (count == capacity) items = realloc(items, (capacity = capacity * 2 + 1000) * sizeof(Item));
	items[count].text = malloc(length * sizeof(UChar) + 1);
	memcpy(items[count].text, text, length * sizeof(UChar));
	items[count++].length = length;
}

int main(int argc, char **argv) {
	static char line[8192];
	if (argc > 1 && !strcmp(argv[1], "--version")) {
		UErrorCode status = U_ZERO_ERROR;
		UVersionInfo version;
		char cldr[U_MAX_VERSION_STRING_LENGTH];
		ulocdata_getCLDRVersion(version, &status);
		u_versionToString(version, cldr);
		printf("ICU %s, CLDR %s, Unicode %s\n", U_ICU_VERSION, cldr, U_UNICODE_VERSION);
		return 0;
	}
	while (fgets(line, sizeof line, stdin)) {
		line[strcspn(line, "\n")] = 0;
		if (line[0] == '@') {
			closeList();
			strcpy(header, line);
			openList();
		} else {
			addItem(line);
		}
	}
	closeList();
	if (unequal) fprintf(stderr, "%d strings do not have the key of their decomposition\n", unequal);
	return 0;
}
