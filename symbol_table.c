#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symbol_table.h"

Symbol *symbol_table[MAX_SYMBOLS];

void init_symbol_table() {
    for (int i = 0; i < MAX_SYMBOLS; i++) {
        symbol_table[i] = NULL;
    }
}

unsigned int hash(const char *str) {
    unsigned int hash = 5381;
    int c;
    while ((c = *str++)) {
        hash = ((hash << 5) + hash) + c;
    }
    return hash % MAX_SYMBOLS;
}

void insert_symbol(const char *name, const char *type, int size) {
    unsigned int index = hash(name);
    Symbol *new_symbol = (Symbol *)malloc(sizeof(Symbol));
    if (!new_symbol) {
        fprintf(stderr, "Memory allocation error\n");
        exit(1);
    }
    new_symbol->name = strdup(name);
    new_symbol->type = strdup(type);
    new_symbol->size = size;
    new_symbol->line = 0;
    new_symbol->next = symbol_table[index];
    symbol_table[index] = new_symbol;
}

Symbol *lookup_symbol(const char *name) {
    unsigned int index = hash(name);
    Symbol *current = symbol_table[index];
    while (current != NULL) {
        if (strcmp(current->name, name) == 0) {
            return current;
        }
        current = current->next;
    }
    return NULL;
}

void print_symbol_table() {
    printf("\n=== Symbol Table ===\n");
    printf("%-20s %-15s %-10s\n", "Name", "Type", "Size");
    printf("------------------------------------------------\n");
    for (int i = 0; i < MAX_SYMBOLS; i++) {
        Symbol *current = symbol_table[i];
        while (current != NULL) {
            printf("%-20s %-15s %-10d\n", 
                   current->name, 
                   current->type, 
                   current->size);
            current = current->next;
        }
    }
}

void free_symbol_table() {
    for (int i = 0; i < MAX_SYMBOLS; i++) {
        Symbol *current = symbol_table[i];
        while (current != NULL) {
            Symbol *temp = current;
            current = current->next;
            free(temp->name);
            free(temp->type);
            free(temp);
        }
    }
}