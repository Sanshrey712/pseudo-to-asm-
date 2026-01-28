%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "pseudo.tab.h"

extern FILE *phase_file;
int token_count = 0;

void add_token(const char *token_type, const char *lexeme);
extern void write_escaped_json_string(FILE *fp, const char *str);
%}

%option noyywrap
%option yylineno

%%

"declare"           { add_token("KEYWORD", yytext); return DECLARE; }
"as"                { add_token("KEYWORD", yytext); return AS; }
"array"             { add_token("KEYWORD", yytext); return ARRAY; }
"of"                { add_token("KEYWORD", yytext); return OF; }
"size"              { add_token("KEYWORD", yytext); return SIZE; }
"integer"           { add_token("TYPE", yytext); return TYPE_INT; }
"float"             { add_token("TYPE", yytext); return TYPE_FLOAT; }
"character"         { add_token("TYPE", yytext); return TYPE_CHAR; }
"string"            { add_token("TYPE", yytext); return TYPE_STRING; }
"if"                { add_token("KEYWORD", yytext); return IF; }
"then"              { add_token("KEYWORD", yytext); return THEN; }
"else"              { add_token("KEYWORD", yytext); return ELSE; }
"end"               { add_token("KEYWORD", yytext); return END; }
"while"             { add_token("KEYWORD", yytext); return WHILE; }
"do"                { add_token("KEYWORD", yytext); return DO; }
"for"               { add_token("KEYWORD", yytext); return FOR; }
"from"              { add_token("KEYWORD", yytext); return FROM; }
"to"                { add_token("KEYWORD", yytext); return TO; }
"step"              { add_token("KEYWORD", yytext); return STEP; }
"function"          { add_token("KEYWORD", yytext); return FUNCTION; }
"procedure"         { add_token("KEYWORD", yytext); return PROCEDURE; }
"return"            { add_token("KEYWORD", yytext); return RETURN; }
"returns"           { add_token("KEYWORD", yytext); return RETURNS; }
"print"             { add_token("KEYWORD", yytext); return PRINT; }
"read"              { add_token("KEYWORD", yytext); return READ; }
"input"             { add_token("KEYWORD", yytext); return INPUT; }
"break"             { add_token("KEYWORD", yytext); return BREAK; }
"continue"          { add_token("KEYWORD", yytext); return CONTINUE; }
"and"               { add_token("OPERATOR", yytext); return AND; }
"or"                { add_token("OPERATOR", yytext); return OR; }
"not"               { add_token("OPERATOR", yytext); return NOT; }
"true"              { add_token("BOOLEAN", yytext); return TRUE; }
"false"             { add_token("BOOLEAN", yytext); return FALSE; }
"struct"            { add_token("KEYWORD", yytext); return STRUCT; }
"typedef"           { add_token("KEYWORD", yytext); return TYPEDEF; }
"enum"              { add_token("KEYWORD", yytext); return ENUM; }
"pointer"           { add_token("KEYWORD", yytext); return POINTER; }
"reference"         { add_token("KEYWORD", yytext); return REFERENCE; }
"address"           { add_token("KEYWORD", yytext); return ADDRESS; }
"dereference"       { add_token("KEYWORD", yytext); return DEREF; }
"null"              { add_token("KEYWORD", yytext); return NULL_PTR; }
"allocate"          { add_token("KEYWORD", yytext); return ALLOCATE; }
"deallocate"        { add_token("KEYWORD", yytext); return DEALLOCATE; }
"free"              { add_token("KEYWORD", yytext); return FREE; }
"new"               { add_token("KEYWORD", yytext); return NEW; }
"switch"            { add_token("KEYWORD", yytext); return SWITCH; }
"case"              { add_token("KEYWORD", yytext); return CASE; }
"default"           { add_token("KEYWORD", yytext); return DEFAULT; }
"boolean"           { add_token("TYPE", yytext); return TYPE_BOOL; }


"+"                 { add_token("OPERATOR", yytext); return PLUS; }
"-"                 { add_token("OPERATOR", yytext); return MINUS; }

"/"                 { add_token("OPERATOR", yytext); return DIVIDE; }
"%"                 { add_token("OPERATOR", yytext); return MODULO; }
"="                 { add_token("OPERATOR", yytext); return ASSIGN; }
"=="                { add_token("OPERATOR", yytext); return EQ; }
"!="                { add_token("OPERATOR", yytext); return NE; }
"<"                 { add_token("OPERATOR", yytext); return LT; }
"<="                { add_token("OPERATOR", yytext); return LE; }
">"                 { add_token("OPERATOR", yytext); return GT; }
">="                { add_token("OPERATOR", yytext); return GE; }

"&"                 { add_token("OPERATOR", yytext); return BITWISE_AND; }
"|"                 { add_token("OPERATOR", yytext); return BITWISE_OR; }
"^"                 { add_token("OPERATOR", yytext); return BITWISE_XOR; }
"~"                 { add_token("OPERATOR", yytext); return BITWISE_NOT; }
"<<"                { add_token("OPERATOR", yytext); return LEFT_SHIFT; }
">>"                { add_token("OPERATOR", yytext); return RIGHT_SHIFT; }

"."                 { add_token("OPERATOR", yytext); return DOT; }
"->"                { add_token("OPERATOR", yytext); return ARROW; }
"*"                 { add_token("OPERATOR", yytext); return STAR; }

"("                 { add_token("DELIMITER", yytext); return LPAREN; }
")"                 { add_token("DELIMITER", yytext); return RPAREN; }
"["                 { add_token("DELIMITER", yytext); return LBRACKET; }
"]"                 { add_token("DELIMITER", yytext); return RBRACKET; }
","                 { add_token("DELIMITER", yytext); return COMMA; }
":"                 { add_token("DELIMITER", yytext); return COLON; }

[a-zA-Z_][a-zA-Z0-9_]*  { 
    add_token("IDENTIFIER", yytext); 
    yylval.string = strdup(yytext); 
    return IDENTIFIER; 
}

\"([^"\\]|\\.)*\"   { 
    add_token("STRING_LITERAL", yytext); 
    yylval.string = strdup(yytext); 
    return STRING_LITERAL; 
}

[0-9]+              { 
    add_token("INTEGER_LITERAL", yytext); 
    yylval.integer = atoi(yytext); 
    return INTEGER_LITERAL; 
}

[0-9]+\.[0-9]+      { 
    add_token("FLOAT_LITERAL", yytext); 
    yylval.floating = atof(yytext); 
    return FLOAT_LITERAL; 
}

'.'                 { 
    add_token("CHAR_LITERAL", yytext); 
    yylval.character = yytext[1]; 
    return CHAR_LITERAL; 
}

"//".*              { /* single-line comment */ }

[ \t]+              { /* whitespace */ }

\n                  { /* newline handled by yylineno option */ }

.                   { 
    fprintf(stderr, "Lexical Error: Unknown character '%s' at line %d\n", yytext, yylineno); 
}

%%

extern void add_token_to_phase(const char *type, const char *lexeme, int line);

void add_token(const char *token_type, const char *lexeme) {
    token_count++;
    add_token_to_phase(token_type, lexeme, yylineno);
}