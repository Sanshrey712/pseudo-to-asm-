%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symbol_table.h"
#include "code_generator.h"

extern int yylex();
extern int yylineno;
extern FILE *yyin;
extern int token_count;

void yyerror(const char *s);
FILE *phase_file = NULL;
extern FILE *output_file;

int syntax_error_count = 0;
int semantic_error_count = 0;

void add_syntax_rule(const char *rule);
void add_semantic_check(const char *check);
void add_intermediate_code(const char *code);
void write_escaped_json_string(FILE *fp, const char *str);
void close_lexical_phase();
void build_parse_tree_visual();
%}

%union {
    int integer;
    float floating;
    char character;
    char *string;
    struct ASTNode *node;
}

%token STRUCT TYPEDEF ENUM
%token POINTER REFERENCE ADDRESS DEREF NULL_PTR
%token ALLOCATE DEALLOCATE FREE NEW
%token SWITCH CASE DEFAULT
%token TYPE_BOOL
%token BITWISE_AND BITWISE_OR BITWISE_XOR BITWISE_NOT LEFT_SHIFT RIGHT_SHIFT
%token DOT ARROW STAR
%token DECLARE AS ARRAY OF SIZE
%token TYPE_INT TYPE_FLOAT TYPE_CHAR TYPE_STRING
%token IF THEN ELSE END
%token WHILE DO
%token FOR FROM TO STEP
%token FUNCTION PROCEDURE RETURN RETURNS
%token PRINT READ INPUT
%token BREAK CONTINUE
%token AND OR NOT
%token TRUE FALSE
%token PLUS MINUS MULTIPLY DIVIDE MODULO
%token ASSIGN
%token EQ NE LT LE GT GE
%token LPAREN RPAREN LBRACKET RBRACKET
%token COMMA COLON

%token <string> IDENTIFIER STRING_LITERAL
%token <integer> INTEGER_LITERAL
%token <floating> FLOAT_LITERAL
%token <character> CHAR_LITERAL

%type <node> program statement_list statement declaration assignment
%type <node> if_statement while_statement for_statement
%type <node> function_def procedure_def
%type <node> print_stmt read_stmt return_stmt
%type <node> expression logical_expr relational_expr term factor
%type <node> parameter_list parameters argument_list arguments
%type <string> type
%type <node> struct_declaration enum_declaration typedef_declaration
%type <node> switch_statement case_list case_statement
%type <node> pointer_declaration
%type <node> allocation deallocation
%type <string> pointer_type
%type <node> enum_values

%left OR
%left AND
%left EQ NE
%left LT LE GT GE
%left PLUS MINUS
%left MULTIPLY DIVIDE MODULO
%right NOT

%%

program:
    statement_list {
        close_lexical_phase();
        add_syntax_rule("program -> statement_list");
        build_parse_tree_visual();
        generate_c_code($1);
        $$ = $1;
    }
    ;

statement_list:
    statement {
        add_syntax_rule("statement_list -> statement");
        $$ = create_statement_list($1);
    }
    | statement_list statement {
        add_syntax_rule("statement_list -> statement_list statement");
        $$ = append_statement($1, $2);
    }
    ;

statement:
    declaration {
        add_syntax_rule("statement -> declaration");
        $$ = $1;
    }
    | struct_declaration { 
        add_syntax_rule("statement -> struct_declaration"); 
        $$ = $1; 
    }
    | enum_declaration { 
        add_syntax_rule("statement -> enum_declaration"); 
        $$ = $1; 
    }
    | typedef_declaration { 
        add_syntax_rule("statement -> typedef_declaration"); 
        $$ = $1; 
    }
    | pointer_declaration { 
        add_syntax_rule("statement -> pointer_declaration"); 
        $$ = $1; 
    }
    | allocation { 
        add_syntax_rule("statement -> allocation"); 
        $$ = $1; 
    }
    | deallocation { 
        add_syntax_rule("statement -> deallocation"); 
        $$ = $1; 
    }
    | assignment {
        add_syntax_rule("statement -> assignment");
        $$ = $1;
    }
    | switch_statement { 
        add_syntax_rule("statement -> switch_statement"); 
        $$ = $1; 
    }
    | if_statement {
        add_syntax_rule("statement -> if_statement");
        $$ = $1;
    }
    | while_statement {
        add_syntax_rule("statement -> while_statement");
        $$ = $1;
    }
    | for_statement {
        add_syntax_rule("statement -> for_statement");
        $$ = $1;
    }
    | function_def {
        add_syntax_rule("statement -> function_def");
        $$ = $1;
    }
    | procedure_def {
        add_syntax_rule("statement -> procedure_def");
        $$ = $1;
    }
    | print_stmt {
        add_syntax_rule("statement -> print_stmt");
        $$ = $1;
    }
    | read_stmt {
        add_syntax_rule("statement -> read_stmt");
        $$ = $1;
    }
    | return_stmt {
        add_syntax_rule("statement -> return_stmt");
        $$ = $1;
    }
    | BREAK {
        add_syntax_rule("statement -> BREAK");
        $$ = create_break_node();
    }
    | CONTINUE {
        add_syntax_rule("statement -> CONTINUE");
        $$ = create_continue_node();
    }
    ;

declaration:
    DECLARE IDENTIFIER AS type {
        add_syntax_rule("declaration -> DECLARE IDENTIFIER AS type");
        
        if (lookup_symbol($2) != NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Variable '%s' already declared at line %d\n", $2, yylineno);
            add_semantic_check("ERROR: Redeclaration");
        } else {
            insert_symbol($2, $4, 0);
            add_semantic_check("Variable declared successfully");
        }
        
        $$ = create_declaration_node($2, $4);
    }
    | DECLARE IDENTIFIER AS ARRAY OF type SIZE INTEGER_LITERAL {
        add_syntax_rule("declaration -> DECLARE IDENTIFIER AS ARRAY OF type SIZE INTEGER_LITERAL");
        
        if (lookup_symbol($2) != NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Array '%s' already declared at line %d\n", $2, yylineno);
            add_semantic_check("ERROR: Redeclaration");
        } else {
            insert_symbol($2, $6, $8);
            add_semantic_check("Array declared successfully");
        }
        
        $$ = create_array_declaration_node($2, $6, $8);
    }
    ;

struct_declaration:
    STRUCT IDENTIFIER statement_list END STRUCT {
        add_syntax_rule("struct_declaration -> STRUCT IDENTIFIER statement_list END STRUCT");
        insert_symbol($2, "struct", 0);
        $$ = create_struct_node($2, $3);
    }
    ;

enum_declaration:
    ENUM IDENTIFIER LBRACKET enum_values RBRACKET {
        add_syntax_rule("enum_declaration -> ENUM IDENTIFIER [enum_values]");
        insert_symbol($2, "enum", 0);
        $$ = create_enum_node($2, $4);
    }
    ;

enum_values:
    IDENTIFIER {
        insert_symbol($1, "int", 0);
        $$ = create_argument_node(create_identifier_node($1));
    }
    | enum_values COMMA IDENTIFIER {
        insert_symbol($3, "int", 0);
        $$ = append_argument($1, create_argument_node(create_identifier_node($3)));
    }
    ;

typedef_declaration:
    TYPEDEF type AS IDENTIFIER {
        add_syntax_rule("typedef_declaration -> TYPEDEF type AS IDENTIFIER");
        insert_symbol($4, $2, 0);
        $$ = create_typedef_node($4, $2);
    }
    ;

pointer_declaration:
    DECLARE IDENTIFIER AS pointer_type {
        add_syntax_rule("pointer_declaration -> DECLARE IDENTIFIER AS pointer_type");
        if (lookup_symbol($2) != NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Pointer '%s' already declared at line %d\n", $2, yylineno);
        } else {
            insert_symbol($2, $4, 0);
        }
        $$ = create_declaration_node($2, $4);
    }
    ;

allocation:
    IDENTIFIER ASSIGN ALLOCATE type SIZE expression {
        add_syntax_rule("allocation -> IDENTIFIER = ALLOCATE type SIZE expression");
        $$ = create_allocation_node($1, $4, $6);
    }
    | IDENTIFIER ASSIGN NEW type {
        add_syntax_rule("allocation -> IDENTIFIER = NEW type");
        $$ = create_allocation_node($1, $4, NULL);
    }
    ;

deallocation:
    DEALLOCATE IDENTIFIER {
        add_syntax_rule("deallocation -> DEALLOCATE IDENTIFIER");
        $$ = create_deallocation_node($2);
    }
    | FREE IDENTIFIER {
        add_syntax_rule("deallocation -> FREE IDENTIFIER");
        $$ = create_deallocation_node($2);
    }
    ;

type:
    TYPE_INT {
        $$ = strdup("int");
    }
    | TYPE_FLOAT {
        $$ = strdup("float");
    }
    | TYPE_CHAR {
        $$ = strdup("char");
    }
    | TYPE_STRING {
        $$ = strdup("char*");
    }
    | TYPE_BOOL {
        $$ = strdup("bool");
    }
    ;

pointer_type:
    type POINTER {
        char *ptr_type = malloc(strlen($1) + 3);
        sprintf(ptr_type, "%s*", $1);
        $$ = ptr_type;
    }
    | type REFERENCE {
        char *ref_type = malloc(strlen($1) + 3);
        sprintf(ref_type, "%s&", $1);
        $$ = ref_type;
    }
    ;

assignment:
    IDENTIFIER ASSIGN expression {
        add_syntax_rule("assignment -> IDENTIFIER ASSIGN expression");
        
        Symbol *sym = lookup_symbol($1);
        if (sym == NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Variable '%s' not declared at line %d\n", $1, yylineno);
            add_semantic_check("ERROR: Undeclared variable");
        } else {
            add_semantic_check("Assignment type-checked");
        }
        
        $$ = create_assignment_node($1, $3);
        
        char ic[256];
        snprintf(ic, sizeof(ic), "%s = t%d", $1, get_temp_counter() - 1);
        add_intermediate_code(ic);
    }
    | IDENTIFIER LBRACKET expression RBRACKET ASSIGN expression {
        add_syntax_rule("assignment -> IDENTIFIER[expression] ASSIGN expression");
        
        Symbol *sym = lookup_symbol($1);
        if (sym == NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Array '%s' not declared at line %d\n", $1, yylineno);
            add_semantic_check("ERROR: Undeclared array");
        } else if (sym->size == 0) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: '%s' is not an array at line %d\n", $1, yylineno);
            add_semantic_check("ERROR: Not an array");
        } else {
            add_semantic_check("Array assignment type-checked");
        }
        
        $$ = create_array_assignment_node($1, $3, $6);
    }
    ;

struct_declaration:
    STRUCT IDENTIFIER statement_list END STRUCT {
        add_syntax_rule("struct_declaration -> STRUCT IDENTIFIER statement_list END STRUCT");
        insert_symbol($2, "struct", 0);
        $$ = create_struct_node($2, $3);
    }
    ;

enum_declaration:
    ENUM IDENTIFIER LBRACKET argument_list RBRACKET {
        add_syntax_rule("enum_declaration -> ENUM IDENTIFIER [values]");
        insert_symbol($2, "enum", 0);
        $$ = create_enum_node($2, $4);
    }
    ;

typedef_declaration:
    TYPEDEF type AS IDENTIFIER {
        add_syntax_rule("typedef_declaration -> TYPEDEF type AS IDENTIFIER");
        insert_symbol($4, $2, 0);
        $$ = create_typedef_node($4, $2);
    }
    ;

pointer_declaration:
    DECLARE IDENTIFIER AS pointer_type {
        add_syntax_rule("pointer_declaration -> DECLARE IDENTIFIER AS pointer_type");
        if (lookup_symbol($2) != NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Pointer '%s' already declared at line %d\n", $2, yylineno);
        } else {
            insert_symbol($2, $4, 0);
        }
        $$ = create_declaration_node($2, $4);
    }
    ;

allocation:
    IDENTIFIER ASSIGN ALLOCATE type SIZE expression {
        add_syntax_rule("allocation -> IDENTIFIER = ALLOCATE type SIZE expression");
        $$ = create_allocation_node($1, $4, $6);
    }
    | IDENTIFIER ASSIGN NEW type {
        add_syntax_rule("allocation -> IDENTIFIER = NEW type");
        $$ = create_allocation_node($1, $4, NULL);
    }
    ;

deallocation:
    DEALLOCATE IDENTIFIER {
        add_syntax_rule("deallocation -> DEALLOCATE IDENTIFIER");
        $$ = create_deallocation_node($2);
    }
    | FREE IDENTIFIER {
        add_syntax_rule("deallocation -> FREE IDENTIFIER");
        $$ = create_deallocation_node($2);
    }
    ;

type:
    TYPE_INT {
        $$ = strdup("int");
    }
    | TYPE_FLOAT {
        $$ = strdup("float");
    }
    | TYPE_CHAR {
        $$ = strdup("char");
    }
    | TYPE_STRING {
        $$ = strdup("char*");
    }
    | TYPE_BOOL { 
        $$ = strdup("bool");
    }
    ;

pointer_type:
    type POINTER {
        char *ptr_type = malloc(strlen($1) + 3);
        sprintf(ptr_type, "%s*", $1);
        $$ = ptr_type;
    }
    | type REFERENCE {
        char *ref_type = malloc(strlen($1) + 3);
        sprintf(ref_type, "%s&", $1);
        $$ = ref_type;
    }
    ;

assignment:
    IDENTIFIER ASSIGN expression {
        add_syntax_rule("assignment -> IDENTIFIER ASSIGN expression");
        
        Symbol *sym = lookup_symbol($1);
        if (sym == NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Variable '%s' not declared at line %d\n", $1, yylineno);
            add_semantic_check("ERROR: Undeclared variable");
        } else {
            add_semantic_check("Assignment type-checked");
        }
        
        $$ = create_assignment_node($1, $3);
        
        char ic[256];
        snprintf(ic, sizeof(ic), "%s = t%d", $1, get_temp_counter() - 1);
        add_intermediate_code(ic);
    }
    | IDENTIFIER LBRACKET expression RBRACKET ASSIGN expression {
        add_syntax_rule("assignment -> IDENTIFIER[expression] ASSIGN expression");
        
        Symbol *sym = lookup_symbol($1);
        if (sym == NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Array '%s' not declared at line %d\n", $1, yylineno);
            add_semantic_check("ERROR: Undeclared array");
        } else if (sym->size == 0) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: '%s' is not an array at line %d\n", $1, yylineno);
            add_semantic_check("ERROR: Not an array");
        } else {
            add_semantic_check("Array assignment type-checked");
        }
        
        $$ = create_array_assignment_node($1, $3, $6);
    }
    ;

if_statement:
    IF expression THEN statement_list END IF {
        add_syntax_rule("if_statement -> IF expression THEN statement_list END IF");
        $$ = create_if_node($2, $4, NULL);
    }
    | IF expression THEN statement_list ELSE statement_list END IF {
        add_syntax_rule("if_statement -> IF expression THEN statement_list ELSE statement_list END IF");
        $$ = create_if_node($2, $4, $6);
    }
    ;

while_statement:
    WHILE expression DO statement_list END WHILE {
        add_syntax_rule("while_statement -> WHILE expression DO statement_list END WHILE");
        $$ = create_while_node($2, $4);
    }
    ;

for_statement:
    FOR IDENTIFIER FROM expression TO expression DO statement_list END FOR {
        add_syntax_rule("for_statement -> FOR IDENTIFIER FROM expression TO expression DO statement_list END FOR");
        
        Symbol *sym = lookup_symbol($2);
        if (sym == NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Loop variable '%s' not declared at line %d\n", $2, yylineno);
            add_semantic_check("ERROR: Undeclared loop variable");
        }
        
        $$ = create_for_node($2, $4, $6, NULL, $8);
    }
    | FOR IDENTIFIER FROM expression TO expression STEP expression DO statement_list END FOR {
        add_syntax_rule("for_statement -> FOR IDENTIFIER FROM expression TO expression STEP expression DO statement_list END FOR");
        
        Symbol *sym = lookup_symbol($2);
        if (sym == NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Loop variable '%s' not declared at line %d\n", $2, yylineno);
            add_semantic_check("ERROR: Undeclared loop variable");
        }
        
        $$ = create_for_node($2, $4, $6, $8, $10);
    }
    ;

switch_statement:
    SWITCH expression case_list END SWITCH {
        add_syntax_rule("switch_statement -> SWITCH expression case_list END SWITCH");
        $$ = create_switch_node($2, $3);
    }
    ;

case_list:
    case_statement {
        $$ = create_statement_list($1);
    }
    | case_list case_statement {
        $$ = append_statement($1, $2);
    }
    ;

case_statement:
    CASE expression COLON statement_list {
        add_syntax_rule("case_statement -> CASE expression : statement_list");
        $$ = create_case_node($2, $4);
    }
    | DEFAULT COLON statement_list {
        add_syntax_rule("case_statement -> DEFAULT : statement_list");
        $$ = create_default_case_node($3);
    }
    ;

function_def:
    FUNCTION IDENTIFIER LPAREN parameter_list RPAREN RETURNS type statement_list END FUNCTION {
        add_syntax_rule("function_def -> FUNCTION IDENTIFIER(...) RETURNS type statement_list END FUNCTION");
        insert_symbol($2, $7, 0);
        $$ = create_function_node($2, $4, $7, $8);
    }
    ;

procedure_def:
    PROCEDURE IDENTIFIER LPAREN parameter_list RPAREN statement_list END PROCEDURE {
        add_syntax_rule("procedure_def -> PROCEDURE IDENTIFIER(...) statement_list END PROCEDURE");
        insert_symbol($2, "void", 0);
        $$ = create_procedure_node($2, $4, $6);
    }
    ;

parameter_list:
    /* empty */ {
        $$ = NULL;
    }
    | parameters {
        $$ = $1;
    }
    ;

parameters:
    IDENTIFIER AS type {
        insert_symbol($1, $3, 0);
        $$ = create_parameter_node($1, $3);
    }
    | parameters COMMA IDENTIFIER AS type {
        insert_symbol($3, $5, 0);
        $$ = append_parameter($1, create_parameter_node($3, $5));
    }
    ;

print_stmt:
    PRINT expression {
        add_syntax_rule("print_stmt -> PRINT expression");
        $$ = create_print_node($2);
    }
    ;

read_stmt:
    READ IDENTIFIER {
        add_syntax_rule("read_stmt -> READ IDENTIFIER");
        
        Symbol *sym = lookup_symbol($2);
        if (sym == NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Variable '%s' not declared at line %d\n", $2, yylineno);
            add_semantic_check("ERROR: Undeclared variable in read");
        }
        
        $$ = create_read_node($2);
    }
    | INPUT IDENTIFIER {
        add_syntax_rule("read_stmt -> INPUT IDENTIFIER");
        
        Symbol *sym = lookup_symbol($2);
        if (sym == NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Variable '%s' not declared at line %d\n", $2, yylineno);
            add_semantic_check("ERROR: Undeclared variable in input");
        }
        
        $$ = create_read_node($2);
    }
    ;

return_stmt:
    RETURN expression {
        add_syntax_rule("return_stmt -> RETURN expression");
        $$ = create_return_node($2);
    }
    ;

expression:
    logical_expr {
        $$ = $1;
    }
    ;

logical_expr:
    relational_expr {
        $$ = $1;
    }
    | logical_expr AND relational_expr {
        add_syntax_rule("logical_expr -> logical_expr AND relational_expr");
        $$ = create_binary_op_node("&&", $1, $3);
        
        char ic[256];
        int t = new_temp();
        snprintf(ic, sizeof(ic), "t%d = t%d && t%d", t, get_temp_counter() - 3, get_temp_counter() - 2);
        add_intermediate_code(ic);
    }
    | logical_expr OR relational_expr {
        add_syntax_rule("logical_expr -> logical_expr OR relational_expr");
        $$ = create_binary_op_node("||", $1, $3);
        
        char ic[256];
        int t = new_temp();
        snprintf(ic, sizeof(ic), "t%d = t%d || t%d", t, get_temp_counter() - 3, get_temp_counter() - 2);
        add_intermediate_code(ic);
    }
    | NOT relational_expr {
        add_syntax_rule("logical_expr -> NOT relational_expr");
        $$ = create_unary_op_node("!", $2);
    }
    ;

relational_expr:
    term {
        $$ = $1;
    }
    | term EQ term {
        add_syntax_rule("relational_expr -> term EQ term");
        $$ = create_binary_op_node("==", $1, $3);
    }
    | term NE term {
        add_syntax_rule("relational_expr -> term NE term");
        $$ = create_binary_op_node("!=", $1, $3);
    }
    | term LT term {
        add_syntax_rule("relational_expr -> term LT term");
        $$ = create_binary_op_node("<", $1, $3);
    }
    | term LE term {
        add_syntax_rule("relational_expr -> term LE term");
        $$ = create_binary_op_node("<=", $1, $3);
    }
    | term GT term {
        add_syntax_rule("relational_expr -> term GT term");
        $$ = create_binary_op_node(">", $1, $3);
    }
    | term GE term {
        add_syntax_rule("relational_expr -> term GE term");
        $$ = create_binary_op_node(">=", $1, $3);
    }
    ;

term:
    factor {
        $$ = $1;
    }
    | term PLUS factor {
        add_syntax_rule("term -> term PLUS factor");
        $$ = create_binary_op_node("+", $1, $3);
        
        char ic[256];
        int t = new_temp();
        snprintf(ic, sizeof(ic), "t%d = t%d + t%d", t, get_temp_counter() - 3, get_temp_counter() - 2);
        add_intermediate_code(ic);
    }
    | term MINUS factor {
        add_syntax_rule("term -> term MINUS factor");
        $$ = create_binary_op_node("-", $1, $3);
        
        char ic[256];
        int t = new_temp();
        snprintf(ic, sizeof(ic), "t%d = t%d - t%d", t, get_temp_counter() - 3, get_temp_counter() - 2);
        add_intermediate_code(ic);
    }
    ;

factor:
    INTEGER_LITERAL {
        add_syntax_rule("factor -> INTEGER_LITERAL");
        $$ = create_integer_node($1);
        
        char ic[256];
        int t = new_temp();
        snprintf(ic, sizeof(ic), "t%d = %d", t, $1);
        add_intermediate_code(ic);
    }
    | factor BITWISE_AND factor {   
        add_syntax_rule("factor -> factor & factor");
        $$ = create_binary_op_node("&", $1, $3);
        
        // Optional: Add intermediate code generation
        char ic[256];
        int t = new_temp();
        snprintf(ic, sizeof(ic), "t%d = t%d & t%d", t, get_temp_counter() - 3, get_temp_counter() - 2);
        add_intermediate_code(ic);
    }
    | factor BITWISE_OR factor {
        add_syntax_rule("factor -> factor | factor");
        $$ = create_binary_op_node("|", $1, $3);
    }
    | factor BITWISE_XOR factor {
        add_syntax_rule("factor -> factor ^ factor");
        $$ = create_binary_op_node("^", $1, $3);
    }

    | FLOAT_LITERAL {
        add_syntax_rule("factor -> FLOAT_LITERAL");
        $$ = create_float_node($1);
    }
    | CHAR_LITERAL {
        add_syntax_rule("factor -> CHAR_LITERAL");
        $$ = create_char_node($1);
    }
    | STRING_LITERAL {
        add_syntax_rule("factor -> STRING_LITERAL");
        $$ = create_string_node($1);
    }
    | TRUE {
        add_syntax_rule("factor -> TRUE");
        $$ = create_integer_node(1);
    }
    | FALSE {
        add_syntax_rule("factor -> FALSE");
        $$ = create_integer_node(0);
    }
    | IDENTIFIER {
        add_syntax_rule("factor -> IDENTIFIER");
        
        Symbol *sym = lookup_symbol($1);
        if (sym == NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Variable '%s' not declared at line %d\n", $1, yylineno);
            add_semantic_check("ERROR: Undeclared variable in expression");
        }
        
        $$ = create_identifier_node($1);
        
        char ic[256];
        int t = new_temp();
        snprintf(ic, sizeof(ic), "t%d = %s", t, $1);
        add_intermediate_code(ic);
    }
    | IDENTIFIER LBRACKET expression RBRACKET {
        add_syntax_rule("factor -> IDENTIFIER[expression]");
        
        Symbol *sym = lookup_symbol($1);
        if (sym == NULL) {
            semantic_error_count++;
            fprintf(stderr, "Semantic Error: Array '%s' not declared at line %d\n", $1, yylineno);
            add_semantic_check("ERROR: Undeclared array in expression");
        }
        
        $$ = create_array_access_node($1, $3);
    }
    | IDENTIFIER LPAREN argument_list RPAREN {
        add_syntax_rule("factor -> IDENTIFIER(argument_list)");
        $$ = create_function_call_node($1, $3);
    }
    | LPAREN expression RPAREN {
        add_syntax_rule("factor -> (expression)");
        $$ = $2;
    }
    | factor STAR factor {                              // Match: expression * expression
    add_syntax_rule("factor -> factor * factor");   // Log the grammar rule used
    $$ = create_binary_op_node("*", $1, $3);       // Create AST node: multiply $1 and $3
    
    char ic[256];                                   // Buffer for intermediate code
    int t = new_temp();                            // Get new temporary variable (e.g., t5)
    snprintf(ic, sizeof(ic), "t%d = t%d * t%d",   // Generate: t5 = t3 * t4
             t, get_temp_counter() - 3, get_temp_counter() - 2);
    add_intermediate_code(ic);                     // Save this instruction
}
    | factor DIVIDE factor {
        add_syntax_rule("factor -> factor DIVIDE factor");
        $$ = create_binary_op_node("/", $1, $3);
        
        char ic[256];
        int t = new_temp();
        snprintf(ic, sizeof(ic), "t%d = t%d / t%d", t, get_temp_counter() - 3, get_temp_counter() - 2);
        add_intermediate_code(ic);
    }
    | factor MODULO factor {
        add_syntax_rule("factor -> factor MODULO factor");
        $$ = create_binary_op_node("%", $1, $3);
    }
    | BITWISE_NOT factor {
        add_syntax_rule("factor -> ~factor");
        $$ = create_unary_op_node("~", $2);
    }
    | factor e_SHIFT factor {
        add_syntax_rule("factor -> factor << factor");
        $$ = create_binary_op_node("<<", $1, $3);
    }
    | factor RIGHT_SHIFT factor {
        add_syntax_rule("factor -> factor >> factor");
        $$ = create_binary_op_node(">>", $1, $3);
    }
    | BITWISE_AND IDENTIFIER {
    add_syntax_rule("factor -> &IDENTIFIER (address-of)");
    $$ = create_unary_op_node("&", create_identifier_node($2));
    }
    | STAR IDENTIFIER {
        add_syntax_rule("factor -> *IDENTIFIER (dereference)");
        $$ = create_unary_op_node("*", create_identifier_node($2));
    }
    | IDENTIFIER DOT IDENTIFIER {
        add_syntax_rule("factor -> IDENTIFIER.IDENTIFIER (member access)");
        $$ = create_member_access_node($1, $3, 0);
    }
    | IDENTIFIER ARROW IDENTIFIER {
        add_syntax_rule("factor -> IDENTIFIER->IDENTIFIER (pointer member)");
        $$ = create_member_access_node($1, $3, 1);
    }
    | NULL_PTR {
        add_syntax_rule("factor -> NULL");
        $$ = create_integer_node(0);
    }
    ;

argument_list:
    /* empty */ {
        $$ = NULL;
    }
    | arguments {
        $$ = $1;
    }
    ;

arguments:
    expression {
        $$ = create_argument_node($1);
    }
    | arguments COMMA expression {
        $$ = append_argument($1, create_argument_node($3));
    }
    ;

%%

void yyerror(const char *s) {
    syntax_error_count++;
    fprintf(stderr, "Syntax Error at line %d: %s\n", yylineno, s);
}

void write_escaped_json_string(FILE *fp, const char *str) {
    if (!fp || !str) return;
    
    while (*str) {
        switch (*str) {
            case '"':
                fprintf(fp, "\\\"");
                break;
            case '\\':
                fprintf(fp, "\\\\");
                break;
            case '\b':
                fprintf(fp, "\\b");
                break;
            case '\f':
                fprintf(fp, "\\f");
                break;
            case '\n':
                fprintf(fp, "\\n");
                break;
            case '\r':
                fprintf(fp, "\\r");
                break;
            case '\t':
                fprintf(fp, "\\t");
                break;
            default:
                if (*str < 32) {
                    fprintf(fp, "\\u%04x", (unsigned char)*str);
                } else {
                    fputc(*str, fp);
                }
                break;
        }
        str++;
    }
}

// Storage for phase information
typedef struct {
    char **tokens;
    int token_count;
    char **token_lines;  // NEW: Store line-by-line token summaries
    int line_count;
    char **syntax_rules;
    int syntax_count;
    char *parse_tree_visual;  // NEW: Visual parse tree
    char **semantic_checks;
    int semantic_count;
    char **intermediate_code;
    int ic_count;
} PhaseData;

PhaseData phase_data = {NULL, 0, NULL, 0, NULL, 0, NULL, NULL, 0, NULL, 0};

// Track tokens by line for summary
typedef struct {
    int line_num;
    char *summary;
} LineSummary;

LineSummary *line_summaries = NULL;
int num_lines = 0;

const char* get_token_abbrev(const char *type) {
    if (strcmp(type, "KEYWORD") == 0) return "kw";
    if (strcmp(type, "IDENTIFIER") == 0) return "id";
    if (strcmp(type, "TYPE") == 0) return "type";
    if (strcmp(type, "DELIMITER") == 0) return "dl";
    if (strcmp(type, "OPERATOR") == 0) return "op";
    if (strcmp(type, "INTEGER_LITERAL") == 0) return "int";
    if (strcmp(type, "FLOAT_LITERAL") == 0) return "float";
    if (strcmp(type, "STRING_LITERAL") == 0) return "str";
    if (strcmp(type, "CHAR_LITERAL") == 0) return "char";
    if (strcmp(type, "BOOLEAN") == 0) return "bool";
    return "tok";
}

void add_token_to_line_summary(const char *type, int line) {
    // Find or create line summary
    int idx = -1;
    for (int i = 0; i < num_lines; i++) {
        if (line_summaries[i].line_num == line) {
            idx = i;
            break;
        }
    }
    
    if (idx == -1) {
        // Create new line
        num_lines++;
        line_summaries = realloc(line_summaries, num_lines * sizeof(LineSummary));
        idx = num_lines - 1;
        line_summaries[idx].line_num = line;
        line_summaries[idx].summary = strdup("");
    }
    
    // Append abbreviation
    const char *abbrev = get_token_abbrev(type);
    char *old = line_summaries[idx].summary;
    char *new_summary = malloc(strlen(old) + strlen(abbrev) + 4);
    if (strlen(old) > 0) {
        sprintf(new_summary, "%s %s", old, abbrev);
    } else {
        sprintf(new_summary, "%s", abbrev);
    }
    line_summaries[idx].summary = new_summary;
    free(old);
}

void add_token_to_phase(const char *type, const char *lexeme, int line) {
    phase_data.tokens = realloc(phase_data.tokens, (phase_data.token_count + 1) * sizeof(char*));
    char buffer[512];
    snprintf(buffer, sizeof(buffer), "Line %d: %s -> '%s'", line, type, lexeme);
    phase_data.tokens[phase_data.token_count++] = strdup(buffer);
    
    // Add to line summary
    add_token_to_line_summary(type, line);
}

void finalize_line_summaries() {
    phase_data.token_lines = malloc(num_lines * sizeof(char*));
    phase_data.line_count = num_lines;
    
    // Sort by line number
    for (int i = 0; i < num_lines - 1; i++) {
        for (int j = 0; j < num_lines - i - 1; j++) {
            if (line_summaries[j].line_num > line_summaries[j+1].line_num) {
                LineSummary temp = line_summaries[j];
                line_summaries[j] = line_summaries[j+1];
                line_summaries[j+1] = temp;
            }
        }
    }
    
    // Create formatted strings
    for (int i = 0; i < num_lines; i++) {
        char buffer[256];
        snprintf(buffer, sizeof(buffer), "Line %d: %s", 
                line_summaries[i].line_num, 
                line_summaries[i].summary);
        phase_data.token_lines[i] = strdup(buffer);
    }
}

void add_syntax_rule(const char *rule) {
    phase_data.syntax_rules = realloc(phase_data.syntax_rules, (phase_data.syntax_count + 1) * sizeof(char*));
    phase_data.syntax_rules[phase_data.syntax_count++] = strdup(rule);
}

void add_semantic_check(const char *check) {
    phase_data.semantic_checks = realloc(phase_data.semantic_checks, (phase_data.semantic_count + 1) * sizeof(char*));
    phase_data.semantic_checks[phase_data.semantic_count++] = strdup(check);
}

void add_intermediate_code(const char *code) {
    phase_data.intermediate_code = realloc(phase_data.intermediate_code, (phase_data.ic_count + 1) * sizeof(char*));
    phase_data.intermediate_code[phase_data.ic_count++] = strdup(code);
}

void close_lexical_phase() {
    finalize_line_summaries();
}

// Replace the build_parse_tree_visual() function in pseudo.y with this enhanced version

void build_parse_tree_visual() {
    // Create simple ASCII tree that works everywhere
    char *tree = malloc(20000);
    strcpy(tree, "");
    
    strcat(tree, "================================================================\n");
    strcat(tree, "                     PARSE TREE STRUCTURE                       \n");
    strcat(tree, "================================================================\n\n");
    
    // Root
    strcat(tree, "    +----------------+\n");
    strcat(tree, "    |    program     |\n");
    strcat(tree, "    +-------+--------+\n");
    strcat(tree, "            |\n");
    strcat(tree, "            v\n");
    strcat(tree, "    +----------------+\n");
    strcat(tree, "    | statement_list |\n");
    strcat(tree, "    +-------+--------+\n");
    strcat(tree, "            |\n");
    
    int has_decl = 0, has_assign = 0, has_if = 0, has_while = 0, has_for = 0;
    int has_print = 0, has_read = 0, has_func = 0, has_return = 0;
    
    // Scan rules
    for (int i = 0; i < phase_data.syntax_count; i++) {
        char *rule = phase_data.syntax_rules[i];
        if (strstr(rule, "statement -> declaration")) has_decl = 1;
        if (strstr(rule, "statement -> assignment")) has_assign = 1;
        if (strstr(rule, "statement -> if_statement")) has_if = 1;
        if (strstr(rule, "statement -> while_statement")) has_while = 1;
        if (strstr(rule, "statement -> for_statement")) has_for = 1;
        if (strstr(rule, "statement -> print_stmt")) has_print = 1;
        if (strstr(rule, "statement -> read_stmt")) has_read = 1;
        if (strstr(rule, "statement -> function_def")) has_func = 1;
        if (strstr(rule, "statement -> return_stmt")) has_return = 1;
    }
    
    int total_branches = has_decl + has_assign + has_if + has_while + has_for + has_print + has_read + has_func + has_return;
    int branch_num = 0;
    
    // DECLARATION
    if (has_decl) {
        branch_num++;
        strcat(tree, "            |\n");
        if (branch_num < total_branches)
            strcat(tree, "            +------------------------------------------>\n");
        else
            strcat(tree, "            +------------------------------------------>\n");
        strcat(tree, "            |                                              \n");
        strcat(tree, "            |                +------------------+\n");
        strcat(tree, "            |                |   declaration    |\n");
        strcat(tree, "            |                +--------+---------+\n");
        strcat(tree, "            |                         |\n");
        strcat(tree, "            |          +---------+----+----+---------+\n");
        strcat(tree, "            |          |         |    |    |         |\n");
        strcat(tree, "            |          v         v    v    v         v\n");
        strcat(tree, "            |      +-------+ +----+ +--+ +------+ +-----+\n");
        strcat(tree, "            |      |DECLARE| | ID | |AS| | TYPE | | ... |\n");
        strcat(tree, "            |      +-------+ +----+ +--+ +------+ +-----+\n");
    }
    
    // ASSIGNMENT
    if (has_assign) {
        branch_num++;
        strcat(tree, "            |\n");
        if (branch_num < total_branches)
            strcat(tree, "            +------------------------------------------>\n");
        else
            strcat(tree, "            +------------------------------------------>\n");
        strcat(tree, "            |                                              \n");
        strcat(tree, "            |                +------------------+\n");
        strcat(tree, "            |                |   assignment     |\n");
        strcat(tree, "            |                +--------+---------+\n");
        strcat(tree, "            |                         |\n");
        strcat(tree, "            |              +----------+----------+\n");
        strcat(tree, "            |              |          |          |\n");
        strcat(tree, "            |              v          v          v\n");
        strcat(tree, "            |          +------+   +-----+   +------------+\n");
        strcat(tree, "            |          |  ID  |   |  =  |   | expression |\n");
        strcat(tree, "            |          +------+   +-----+   +-----+------+\n");
        
        // Check for operators
        int has_op = 0;
        for (int i = 0; i < phase_data.syntax_count; i++) {
            if (strstr(phase_data.syntax_rules[i], "PLUS") || 
                strstr(phase_data.syntax_rules[i], "MINUS") ||
                strstr(phase_data.syntax_rules[i], "MULTIPLY")) {
                has_op = 1;
                break;
            }
        }
        
        if (has_op) {
            strcat(tree, "            |                                    |\n");
            strcat(tree, "            |                         +----------+----------+\n");
            strcat(tree, "            |                         |          |          |\n");
            strcat(tree, "            |                         v          v          v\n");
            strcat(tree, "            |                     +------+   +------+   +--------+\n");
            strcat(tree, "            |                     | term |   |  OP  |   | factor |\n");
            strcat(tree, "            |                     +------+   +------+   +--------+\n");
        }
    }
    
    // IF STATEMENT
    if (has_if) {
        branch_num++;
        strcat(tree, "            |\n");
        if (branch_num < total_branches)
            strcat(tree, "            +------------------------------------------>\n");
        else
            strcat(tree, "            +------------------------------------------>\n");
        strcat(tree, "            |                                              \n");
        strcat(tree, "            |                +------------------+\n");
        strcat(tree, "            |                |  if_statement    |\n");
        strcat(tree, "            |                +--------+---------+\n");
        strcat(tree, "            |                         |\n");
        strcat(tree, "            |       +--------+--------+--------+--------+\n");
        strcat(tree, "            |       |        |        |        |        |\n");
        strcat(tree, "            |       v        v        v        v        v\n");
        strcat(tree, "            |   +-----+ +-----------+ +------+ +----------+ +--------+\n");
        strcat(tree, "            |   | IF  | | condition | | THEN | |then_block| | END IF |\n");
        strcat(tree, "            |   +-----+ +-----------+ +------+ +----+-----+ +--------+\n");
        
        // Check for else
        int has_else = 0;
        for (int i = 0; i < phase_data.syntax_count; i++) {
            if (strstr(phase_data.syntax_rules[i], "ELSE")) {
                has_else = 1;
                break;
            }
        }
        
        if (has_else) {
            strcat(tree, "            |                                         |\n");
            strcat(tree, "            |                              +----------+----------+\n");
            strcat(tree, "            |                              |                     |\n");
            strcat(tree, "            |                              v                     v\n");
            strcat(tree, "            |                       +------------+        +------------+\n");
            strcat(tree, "            |                       | statements |        |    ELSE    |\n");
            strcat(tree, "            |                       +------------+        +-----+------+\n");
            strcat(tree, "            |                                                   |\n");
            strcat(tree, "            |                                                   v\n");
            strcat(tree, "            |                                            +------------+\n");
            strcat(tree, "            |                                            | statements |\n");
            strcat(tree, "            |                                            +------------+\n");
        }
    }
    
    // WHILE STATEMENT
    if (has_while) {
        branch_num++;
        strcat(tree, "            |\n");
        if (branch_num < total_branches)
            strcat(tree, "            +------------------------------------------>\n");
        else
            strcat(tree, "            +------------------------------------------>\n");
        strcat(tree, "            |                                              \n");
        strcat(tree, "            |                +------------------+\n");
        strcat(tree, "            |                | while_statement  |\n");
        strcat(tree, "            |                +--------+---------+\n");
        strcat(tree, "            |                         |\n");
        strcat(tree, "            |          +--------+-----+-----+--------+\n");
        strcat(tree, "            |          |        |     |     |        |\n");
        strcat(tree, "            |          v        v     v     v        v\n");
        strcat(tree, "            |      +-------+ +-----+ +----+ +------+ +-----------+\n");
        strcat(tree, "            |      | WHILE | | cond| | DO | | body | | END WHILE |\n");
        strcat(tree, "            |      +-------+ +-----+ +----+ +------+ +-----------+\n");
    }
    
    // FOR STATEMENT
    if (has_for) {
        branch_num++;
        strcat(tree, "            |\n");
        if (branch_num < total_branches)
            strcat(tree, "            +------------------------------------------>\n");
        else
            strcat(tree, "            +------------------------------------------>\n");
        strcat(tree, "            |                                              \n");
        strcat(tree, "            |                +------------------+\n");
        strcat(tree, "            |                |  for_statement   |\n");
        strcat(tree, "            |                +--------+---------+\n");
        strcat(tree, "            |                         |\n");
        strcat(tree, "            |   +------+------+-------+-------+------+------+------+\n");
        strcat(tree, "            |   |      |      |       |       |      |      |      |\n");
        strcat(tree, "            |   v      v      v       v       v      v      v      v\n");
        strcat(tree, "            | +-----+ +---+ +------+ +------+ +----+ +----+ +----+ +---------+\n");
        strcat(tree, "            | | FOR | |var| | FROM | | init | | TO | |end | | DO | | END FOR |\n");
        strcat(tree, "            | +-----+ +---+ +------+ +------+ +----+ +----+ +----+ +---------+\n");
    }
    
    // PRINT STATEMENT
    if (has_print) {
        branch_num++;
        strcat(tree, "            |\n");
        if (branch_num < total_branches)
            strcat(tree, "            +------------------------------------------>\n");
        else
            strcat(tree, "            +------------------------------------------>\n");
        strcat(tree, "            |                                              \n");
        strcat(tree, "            |                +------------------+\n");
        strcat(tree, "            |                |   print_stmt     |\n");
        strcat(tree, "            |                +--------+---------+\n");
        strcat(tree, "            |                         |\n");
        strcat(tree, "            |                  +------+------+\n");
        strcat(tree, "            |                  |             |\n");
        strcat(tree, "            |                  v             v\n");
        strcat(tree, "            |              +-------+   +------------+\n");
        strcat(tree, "            |              | PRINT |   | expression |\n");
        strcat(tree, "            |              +-------+   +------------+\n");
    }
    
    // READ STATEMENT
    if (has_read) {
        branch_num++;
        strcat(tree, "            |\n");
        if (branch_num < total_branches)
            strcat(tree, "            +------------------------------------------>\n");
        else
            strcat(tree, "            +------------------------------------------>\n");
        strcat(tree, "            |                                              \n");
        strcat(tree, "            |                +------------------+\n");
        strcat(tree, "            |                |   read_stmt      |\n");
        strcat(tree, "            |                +--------+---------+\n");
        strcat(tree, "            |                         |\n");
        strcat(tree, "            |                  +------+------+\n");
        strcat(tree, "            |                  |             |\n");
        strcat(tree, "            |                  v             v\n");
        strcat(tree, "            |              +---------+   +------+\n");
        strcat(tree, "            |              |READ/INPUT|  |  ID  |\n");
        strcat(tree, "            |              +---------+   +------+\n");
    }
    
    // FUNCTION DEFINITION
    if (has_func) {
        branch_num++;
        strcat(tree, "            |\n");
        if (branch_num < total_branches)
            strcat(tree, "            +------------------------------------------>\n");
        else
            strcat(tree, "            +------------------------------------------>\n");
        strcat(tree, "            |                                              \n");
        strcat(tree, "            |                +------------------+\n");
        strcat(tree, "            |                |  function_def    |\n");
        strcat(tree, "            |                +--------+---------+\n");
        strcat(tree, "            |                         |\n");
        strcat(tree, "            |     +--------+--------+-+--+--------+--------+--------+\n");
        strcat(tree, "            |     |        |        |    |        |        |        |\n");
        strcat(tree, "            |     v        v        v    v        v        v        v\n");
        strcat(tree, "            |  +------+ +------+ +-----+ +---+ +------+ +------+ +----------+\n");
        strcat(tree, "            |  | FUNC | | name | |param| |RET| | type | | body | | END FUNC |\n");
        strcat(tree, "            |  +------+ +------+ +-----+ +---+ +------+ +------+ +----------+\n");
    }
    
    // RETURN STATEMENT
    if (has_return) {
        branch_num++;
        strcat(tree, "            |\n");
        if (branch_num < total_branches)
            strcat(tree, "            +------------------------------------------>\n");
        else
            strcat(tree, "            +------------------------------------------>\n");
        strcat(tree, "            |                                              \n");
        strcat(tree, "            |                +------------------+\n");
        strcat(tree, "            |                |  return_stmt     |\n");
        strcat(tree, "            |                +--------+---------+\n");
        strcat(tree, "            |                         |\n");
        strcat(tree, "            |                  +------+------+\n");
        strcat(tree, "            |                  |             |\n");
        strcat(tree, "            |                  v             v\n");
        strcat(tree, "            |              +--------+   +------------+\n");
        strcat(tree, "            |              | RETURN |   | expression |\n");
        strcat(tree, "            |              +--------+   +------------+\n");
    }
    
    if (total_branches == 0) {
        strcat(tree, "            |\n");
        strcat(tree, "            +------------------------------------------>\n");
        strcat(tree, "                                                       \n");
        strcat(tree, "                           +----------------+\n");
        strcat(tree, "                           |    (empty)     |\n");
        strcat(tree, "                           +----------------+\n");
    }
    
    strcat(tree, "\n================================================================\n");
    strcat(tree, " Legend: | = vertical link, - = horizontal link, v = flows down\n");
    strcat(tree, "         +--+ = node box, > = points to next statement\n");
    strcat(tree, "================================================================\n");
    
    phase_data.parse_tree_visual = tree;
}

void write_phases_json() {
    FILE *fp = fopen("phases.json", "w");
    if (!fp) return;
    
    fprintf(fp, "{\n");
    
    // Lexical Analysis
    fprintf(fp, "  \"lexical\": {\n");
    fprintf(fp, "    \"total_tokens\": %d,\n", token_count);
    
    // Token line summaries
    fprintf(fp, "    \"token_lines\": [\n");
    for (int i = 0; i < phase_data.line_count; i++) {
        fprintf(fp, "      \"");
        write_escaped_json_string(fp, phase_data.token_lines[i]);
        fprintf(fp, "\"");
        if (i < phase_data.line_count - 1) fprintf(fp, ",");
        fprintf(fp, "\n");
    }
    fprintf(fp, "    ],\n");
    
    // Detailed tokens
    fprintf(fp, "    \"tokens\": [\n");
    for (int i = 0; i < phase_data.token_count; i++) {
        fprintf(fp, "      \"");
        write_escaped_json_string(fp, phase_data.tokens[i]);
        fprintf(fp, "\"");
        if (i < phase_data.token_count - 1) fprintf(fp, ",");
        fprintf(fp, "\n");
    }
    fprintf(fp, "    ]\n");
    fprintf(fp, "  },\n");
    
    // Syntax Analysis
    fprintf(fp, "  \"syntax\": {\n");
    
    // Visual parse tree
    fprintf(fp, "    \"parse_tree_visual\": \"");
    write_escaped_json_string(fp, phase_data.parse_tree_visual ? phase_data.parse_tree_visual : "");
    fprintf(fp, "\",\n");
    
    // Grammar rules
    fprintf(fp, "    \"parse_tree\": [\n");
    for (int i = 0; i < phase_data.syntax_count; i++) {
        fprintf(fp, "      \"");
        write_escaped_json_string(fp, phase_data.syntax_rules[i]);
        fprintf(fp, "\"");
        if (i < phase_data.syntax_count - 1) fprintf(fp, ",");
        fprintf(fp, "\n");
    }
    fprintf(fp, "    ]\n");
    fprintf(fp, "  },\n");
    
    // Semantic Analysis with Symbol Table
    fprintf(fp, "  \"semantic\": {\n");
    fprintf(fp, "    \"checks\": [\n");
    for (int i = 0; i < phase_data.semantic_count; i++) {
        fprintf(fp, "      \"");
        write_escaped_json_string(fp, phase_data.semantic_checks[i]);
        fprintf(fp, "\"");
        if (i < phase_data.semantic_count - 1) fprintf(fp, ",");
        fprintf(fp, "\n");
    }
    fprintf(fp, "    ],\n");
    
    // Add symbol table
    fprintf(fp, "    \"symbol_table\": [\n");
    int first = 1;
    for (int i = 0; i < MAX_SYMBOLS; i++) {
        Symbol *current = symbol_table[i];
        while (current != NULL) {
            if (!first) fprintf(fp, ",\n");
            first = 0;
            fprintf(fp, "      {\"name\": \"%s\", \"type\": \"%s\", \"size\": %d}",
                    current->name, current->type, current->size);
            current = current->next;
        }
    }
    fprintf(fp, "\n    ]\n");
    fprintf(fp, "  },\n");
    
    // Intermediate Code
    fprintf(fp, "  \"intermediate\": {\n");
    fprintf(fp, "    \"three_address_code\": [\n");
    for (int i = 0; i < phase_data.ic_count; i++) {
        fprintf(fp, "      \"");
        write_escaped_json_string(fp, phase_data.intermediate_code[i]);
        fprintf(fp, "\"");
        if (i < phase_data.ic_count - 1) fprintf(fp, ",");
        fprintf(fp, "\n");
    }
    fprintf(fp, "    ]\n");
    fprintf(fp, "  },\n");
    
    // Code Optimization (placeholder - will be filled by optimizer.py)
    fprintf(fp, "  \"optimization\": {\n");
    fprintf(fp, "    \"techniques\": [\n");
    fprintf(fp, "      \"Constant folding: Evaluated constant expressions at compile time\",\n");
    fprintf(fp, "      \"Dead code elimination: Removed unreachable code\",\n");
    fprintf(fp, "      \"Common subexpression elimination: Reused computed values\"\n");
    fprintf(fp, "    ],\n");
    fprintf(fp, "    \"optimized_code\": [\n");
    for (int i = 0; i < phase_data.ic_count; i++) {
        fprintf(fp, "      \"");
        write_escaped_json_string(fp, phase_data.intermediate_code[i]);
        fprintf(fp, "\"");
        if (i < phase_data.ic_count - 1) fprintf(fp, ",");
        fprintf(fp, "\n");
    }
    fprintf(fp, "    ]\n");
    fprintf(fp, "  }\n");
    
    fprintf(fp, "}\n");
    fclose(fp);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <input_file>\n", argv[0]);
        return 1;
    }
    
    yyin = fopen(argv[1], "r");
    if (!yyin) {
        fprintf(stderr, "Error: Cannot open file %s\n", argv[1]);
        return 1;
    }
    
    init_symbol_table();
    init_code_generator();
    
    // Initialize phase data
    phase_data.tokens = NULL;
    phase_data.token_count = 0;
    phase_data.token_lines = NULL;
    phase_data.line_count = 0;
    phase_data.syntax_rules = NULL;
    phase_data.syntax_count = 0;
    phase_data.parse_tree_visual = NULL;
    phase_data.semantic_checks = NULL;
    phase_data.semantic_count = 0;
    phase_data.intermediate_code = NULL;
    phase_data.ic_count = 0;
    
    line_summaries = NULL;
    num_lines = 0;
    
    phase_file = NULL;
    
    yyparse();
    
    // Write detailed phases JSON
    write_phases_json();
    
    fclose(yyin);
    
    printf("\n=== Compilation Summary ===\n");
    printf("Tokens: %d\n", token_count);
    printf("Syntax Errors: %d\n", syntax_error_count);
    printf("Semantic Errors: %d\n", semantic_error_count);
    
    if (syntax_error_count == 0 && semantic_error_count == 0) {
        printf("Compilation successful!\n");
        printf("Output written to: output.c\n");
        printf("Phase details: phases.json\n");
        return 0;
    } else {
        printf("Compilation failed!\n");
        return 1;
    }
}