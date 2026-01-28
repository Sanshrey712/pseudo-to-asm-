#ifndef CODE_GENERATOR_H
#define CODE_GENERATOR_H

#include <stdio.h>

typedef enum {
    NODE_PROGRAM,
    NODE_DECLARATION,
    NODE_ARRAY_DECLARATION,
    NODE_ASSIGNMENT,
    NODE_ARRAY_ASSIGNMENT,
    NODE_IF,
    NODE_WHILE,
    NODE_FOR,
    NODE_FUNCTION,
    NODE_PROCEDURE,
    NODE_PRINT,
    NODE_READ,
    NODE_RETURN,
    NODE_BREAK,
    NODE_CONTINUE,
    NODE_BINARY_OP,
    NODE_UNARY_OP,
    NODE_INTEGER,
    NODE_FLOAT,
    NODE_CHAR,
    NODE_STRING,
    NODE_IDENTIFIER,
    NODE_ARRAY_ACCESS,
    NODE_FUNCTION_CALL,
    NODE_STATEMENT_LIST,
    NODE_PARAMETER,
    NODE_ARGUMENT,
    NODE_STRUCT,
    NODE_ENUM,
    NODE_TYPEDEF,
    NODE_SWITCH,
    NODE_CASE,
    NODE_DEFAULT_CASE,
    NODE_ALLOCATION,
    NODE_DEALLOCATION,
    NODE_MEMBER_ACCESS,
    NODE_ADDRESS_OF,
    NODE_POINTER_DEREF
} NodeType;

typedef struct ASTNode {
    NodeType type;
    union {
        int integer_value;
        float float_value;
        char char_value;
        char *string_value;
        char *identifier;
    } data;
    
    char *op;
    char *var_type;
    int array_size;
    
    struct ASTNode *left;
    struct ASTNode *right;
    struct ASTNode *condition;
    struct ASTNode *then_branch;
    struct ASTNode *else_branch;
    struct ASTNode *body;
    struct ASTNode *init;
    struct ASTNode *end;
    struct ASTNode *step;
    struct ASTNode *parameters;
    struct ASTNode *arguments;
    struct ASTNode *next;

    int is_pointer;
    int is_reference;
    char *member_name;
    struct ASTNode *cases;       // For switch statement
    struct ASTNode *members;     // For struct
    struct ASTNode *enum_values;

} ASTNode;

extern FILE *output_file;
extern int temp_counter;
extern int label_counter;

void init_code_generator();
int new_temp();
int get_temp_counter();
int new_label();

ASTNode *create_statement_list(ASTNode *statement);
ASTNode *append_statement(ASTNode *list, ASTNode *statement);
ASTNode *create_declaration_node(char *name, char *type);
ASTNode *create_array_declaration_node(char *name, char *type, int size);
ASTNode *create_assignment_node(char *name, ASTNode *expr);
ASTNode *create_array_assignment_node(char *name, ASTNode *index, ASTNode *expr);
ASTNode *create_if_node(ASTNode *condition, ASTNode *then_branch, ASTNode *else_branch);
ASTNode *create_while_node(ASTNode *condition, ASTNode *body);
ASTNode *create_for_node(char *var, ASTNode *init, ASTNode *end, ASTNode *step, ASTNode *body);
ASTNode *create_function_node(char *name, ASTNode *params, char *return_type, ASTNode *body);
ASTNode *create_procedure_node(char *name, ASTNode *params, ASTNode *body);
ASTNode *create_print_node(ASTNode *expr);
ASTNode *create_read_node(char *var);
ASTNode *create_return_node(ASTNode *expr);
ASTNode *create_break_node();
ASTNode *create_continue_node();
ASTNode *create_binary_op_node(char *op, ASTNode *left, ASTNode *right);
ASTNode *create_unary_op_node(char *op, ASTNode *operand);
ASTNode *create_integer_node(int value);
ASTNode *create_float_node(float value);
ASTNode *create_char_node(char value);
ASTNode *create_string_node(char *value);
ASTNode *create_identifier_node(char *name);
ASTNode *create_array_access_node(char *name, ASTNode *index);
ASTNode *create_function_call_node(char *name, ASTNode *args);
ASTNode *create_parameter_node(char *name, char *type);
ASTNode *append_parameter(ASTNode *list, ASTNode *param);
ASTNode *create_argument_node(ASTNode *expr);
ASTNode *append_argument(ASTNode *list, ASTNode *arg);
ASTNode *create_struct_node(char *name, ASTNode *members);
ASTNode *create_enum_node(char *name, ASTNode *values);
ASTNode *create_typedef_node(char *new_name, char *base_type);
ASTNode *create_switch_node(ASTNode *expr, ASTNode *cases);
ASTNode *create_case_node(ASTNode *value, ASTNode *statements);
ASTNode *create_default_case_node(ASTNode *statements);
ASTNode *create_allocation_node(char *var, char *type, ASTNode *size);
ASTNode *create_deallocation_node(char *var);
ASTNode *create_member_access_node(char *struct_name, char *member, int is_pointer);

void generate_c_code(ASTNode *root);
void generate_node(ASTNode *node, int indent);
void print_indent(int indent);

#endif