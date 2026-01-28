#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

#define MAX_SYMBOLS 1000

typedef struct Symbol {
    char *name;
    char *type;
    int size;
    int line;
    struct Symbol *next;
} Symbol;

extern Symbol *symbol_table[MAX_SYMBOLS];

void init_symbol_table();
unsigned int hash(const char *str);
void insert_symbol(const char *name, const char *type, int size);
Symbol *lookup_symbol(const char *name);
void print_symbol_table();
void free_symbol_table();

#endif