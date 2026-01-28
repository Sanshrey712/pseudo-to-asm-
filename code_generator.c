#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "code_generator.h"
#include "symbol_table.h"

FILE *output_file = NULL;
int temp_counter = 0;
int label_counter = 0;

void init_code_generator() {
    output_file = fopen("output.c", "w");
    if (!output_file) {
        fprintf(stderr, "Error: Cannot create output file\n");
        exit(1);
    }
    
    fprintf(output_file, "#include <stdio.h>\n");
    fprintf(output_file, "#include <stdlib.h>\n");
    fprintf(output_file, "#include <string.h>\n\n");
    
    temp_counter = 0;
    label_counter = 0;
}

int new_temp() {
    return temp_counter++;
}

int get_temp_counter() {
    return temp_counter;
}

int new_label() {
    return label_counter++;
}

ASTNode *create_statement_list(ASTNode *statement) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_STATEMENT_LIST;
    node->left = statement;
    node->next = NULL;
    return node;
}

ASTNode *append_statement(ASTNode *list, ASTNode *statement) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_STATEMENT_LIST;
    node->left = statement;
    node->next = NULL;
    
    ASTNode *current = list;
    while (current->next != NULL) {
        current = current->next;
    }
    current->next = node;
    
    return list;
}

ASTNode *create_declaration_node(char *name, char *type) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_DECLARATION;
    node->data.identifier = strdup(name);
    node->var_type = strdup(type);
    node->array_size = 0;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_array_declaration_node(char *name, char *type, int size) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_ARRAY_DECLARATION;
    node->data.identifier = strdup(name);
    node->var_type = strdup(type);
    node->array_size = size;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_assignment_node(char *name, ASTNode *expr) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_ASSIGNMENT;
    node->data.identifier = strdup(name);
    node->right = expr;
    node->left = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_array_assignment_node(char *name, ASTNode *index, ASTNode *expr) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_ARRAY_ASSIGNMENT;
    node->data.identifier = strdup(name);
    node->left = index;
    node->right = expr;
    node->next = NULL;
    return node;
}

ASTNode *create_if_node(ASTNode *condition, ASTNode *then_branch, ASTNode *else_branch) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_IF;
    node->condition = condition;
    node->then_branch = then_branch;
    node->else_branch = else_branch;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_while_node(ASTNode *condition, ASTNode *body) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_WHILE;
    node->condition = condition;
    node->body = body;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_for_node(char *var, ASTNode *init, ASTNode *end, ASTNode *step, ASTNode *body) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_FOR;
    node->data.identifier = strdup(var);
    node->init = init;
    node->end = end;
    node->step = step;
    node->body = body;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_function_node(char *name, ASTNode *params, char *return_type, ASTNode *body) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_FUNCTION;
    node->data.identifier = strdup(name);
    node->parameters = params;
    node->var_type = strdup(return_type);
    node->body = body;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_procedure_node(char *name, ASTNode *params, ASTNode *body) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_PROCEDURE;
    node->data.identifier = strdup(name);
    node->parameters = params;
    node->var_type = strdup("void");
    node->body = body;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_print_node(ASTNode *expr) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_PRINT;
    node->left = expr;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_read_node(char *var) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_READ;
    node->data.identifier = strdup(var);
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_return_node(ASTNode *expr) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_RETURN;
    node->left = expr;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_break_node() {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_BREAK;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_continue_node() {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_CONTINUE;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_binary_op_node(char *op, ASTNode *left, ASTNode *right) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_BINARY_OP;
    node->op = strdup(op);
    node->left = left;
    node->right = right;
    node->next = NULL;
    return node;
}

ASTNode *create_unary_op_node(char *op, ASTNode *operand) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_UNARY_OP;
    node->op = strdup(op);
    node->left = operand;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_integer_node(int value) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_INTEGER;
    node->data.integer_value = value;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_float_node(float value) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_FLOAT;
    node->data.float_value = value;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_char_node(char value) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_CHAR;
    node->data.char_value = value;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_string_node(char *value) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_STRING;
    node->data.string_value = strdup(value);
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_identifier_node(char *name) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_IDENTIFIER;
    node->data.identifier = strdup(name);
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_array_access_node(char *name, ASTNode *index) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_ARRAY_ACCESS;
    node->data.identifier = strdup(name);
    node->left = index;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_function_call_node(char *name, ASTNode *args) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_FUNCTION_CALL;
    node->data.identifier = strdup(name);
    node->arguments = args;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_parameter_node(char *name, char *type) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_PARAMETER;
    node->data.identifier = strdup(name);
    node->var_type = strdup(type);
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *append_parameter(ASTNode *list, ASTNode *param) {
    if (!list) return param;
    ASTNode *current = list;
    while (current->next != NULL) {
        current = current->next;
    }
    current->next = param;
    return list;
}

ASTNode *create_argument_node(ASTNode *expr) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_ARGUMENT;
    node->left = expr;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *append_argument(ASTNode *list, ASTNode *arg) {
    if (!list) return arg;
    ASTNode *current = list;
    while (current->next != NULL) {
        current = current->next;
    }
    current->next = arg;
    return list;
}

ASTNode *create_struct_node(char *name, ASTNode *members) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_STRUCT;
    node->data.identifier = strdup(name);
    node->members = members;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_enum_node(char *name, ASTNode *values) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_ENUM;
    node->data.identifier = strdup(name);
    node->enum_values = values;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_typedef_node(char *new_name, char *base_type) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_TYPEDEF;
    node->data.identifier = strdup(new_name);
    node->var_type = strdup(base_type);
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_switch_node(ASTNode *expr, ASTNode *cases) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_SWITCH;
    node->condition = expr;
    node->cases = cases;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_case_node(ASTNode *value, ASTNode *statements) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_CASE;
    node->condition = value;
    node->body = statements;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_default_case_node(ASTNode *statements) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_DEFAULT_CASE;
    node->body = statements;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_allocation_node(char *var, char *type, ASTNode *size) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_ALLOCATION;
    node->data.identifier = strdup(var);
    node->var_type = strdup(type);
    node->left = size;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_deallocation_node(char *var) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_DEALLOCATION;
    node->data.identifier = strdup(var);
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

ASTNode *create_member_access_node(char *struct_name, char *member, int is_pointer) {
    ASTNode *node = (ASTNode *)malloc(sizeof(ASTNode));
    node->type = NODE_MEMBER_ACCESS;
    node->data.identifier = strdup(struct_name);
    node->member_name = strdup(member);
    node->is_pointer = is_pointer;
    node->left = NULL;
    node->right = NULL;
    node->next = NULL;
    return node;
}

void print_indent(int indent) {
    for (int i = 0; i < indent; i++) {
        fprintf(output_file, "    ");
    }
}

void generate_expression(ASTNode *node);

void generate_node(ASTNode *node, int indent) {
    if (!node) return;
    
    switch (node->type) {
        case NODE_STATEMENT_LIST:
            generate_node(node->left, indent);
            if (node->next) {
                generate_node(node->next, indent);
            }
            break;
            
        case NODE_DECLARATION:
            print_indent(indent);
            fprintf(output_file, "%s %s;\n", node->var_type, node->data.identifier);
            break;
            
        case NODE_ARRAY_DECLARATION:
            print_indent(indent);
            fprintf(output_file, "%s %s[%d];\n", node->var_type, node->data.identifier, node->array_size);
            break;
            
        case NODE_ASSIGNMENT:
            print_indent(indent);
            fprintf(output_file, "%s = ", node->data.identifier);
            generate_expression(node->right);
            fprintf(output_file, ";\n");
            break;
            
        case NODE_ARRAY_ASSIGNMENT:
            print_indent(indent);
            fprintf(output_file, "%s[", node->data.identifier);
            generate_expression(node->left);
            fprintf(output_file, "] = ");
            generate_expression(node->right);
            fprintf(output_file, ";\n");
            break;
            
        case NODE_IF:
            print_indent(indent);
            fprintf(output_file, "if (");
            generate_expression(node->condition);
            fprintf(output_file, ") {\n");
            generate_node(node->then_branch, indent + 1);
            print_indent(indent);
            fprintf(output_file, "}");
            if (node->else_branch) {
                fprintf(output_file, " else {\n");
                generate_node(node->else_branch, indent + 1);
                print_indent(indent);
                fprintf(output_file, "}");
            }
            fprintf(output_file, "\n");
            break;
            
        case NODE_WHILE:
            print_indent(indent);
            fprintf(output_file, "while (");
            generate_expression(node->condition);
            fprintf(output_file, ") {\n");
            generate_node(node->body, indent + 1);
            print_indent(indent);
            fprintf(output_file, "}\n");
            break;
            
        case NODE_FOR:
            print_indent(indent);
            fprintf(output_file, "for (%s = ", node->data.identifier);
            generate_expression(node->init);
            fprintf(output_file, "; %s <= ", node->data.identifier);
            generate_expression(node->end);
            fprintf(output_file, "; %s", node->data.identifier);
            if (node->step) {
                fprintf(output_file, " += ");
                generate_expression(node->step);
            } else {
                fprintf(output_file, "++");
            }
            fprintf(output_file, ") {\n");
            generate_node(node->body, indent + 1);
            print_indent(indent);
            fprintf(output_file, "}\n");
            break;
            
        case NODE_FUNCTION:
        case NODE_PROCEDURE:
            print_indent(indent);
            fprintf(output_file, "%s %s(", node->var_type, node->data.identifier);
            
            ASTNode *param = node->parameters;
            while (param) {
                fprintf(output_file, "%s %s", param->var_type, param->data.identifier);
                if (param->next) {
                    fprintf(output_file, ", ");
                }
                param = param->next;
            }
            
            fprintf(output_file, ") {\n");
            generate_node(node->body, indent + 1);
            print_indent(indent);
            fprintf(output_file, "}\n");
            break;
            
        case NODE_PRINT:
            print_indent(indent);
            fprintf(output_file, "printf(\"%%d\\n\", ");
            generate_expression(node->left);
            fprintf(output_file, ");\n");
            break;
            
        case NODE_READ:
            print_indent(indent);
            fprintf(output_file, "scanf(\"%%d\", &%s);\n", node->data.identifier);
            break;
            
        case NODE_RETURN:
            print_indent(indent);
            fprintf(output_file, "return ");
            generate_expression(node->left);
            fprintf(output_file, ";\n");
            break;
            
        case NODE_BREAK:
            print_indent(indent);
            fprintf(output_file, "break;\n");
            break;
            
        case NODE_CONTINUE:
            print_indent(indent);
            fprintf(output_file, "continue;\n");
            break;

        case NODE_STRUCT:
        print_indent(indent);
        fprintf(output_file, "typedef struct {\n");
        generate_node(node->members, indent + 1);
        print_indent(indent);
        fprintf(output_file, "} %s;\n", node->data.identifier);
        break;

        case NODE_ENUM:
            print_indent(indent);
            fprintf(output_file, "typedef enum {\n");
            ASTNode *enum_val = node->enum_values;
            int enum_count = 0;
            while (enum_val) {
                print_indent(indent + 1);
                generate_expression(enum_val->left);
                if (enum_val->next) fprintf(output_file, ",");
                fprintf(output_file, "\n");
                enum_val = enum_val->next;
                enum_count++;
            }
            print_indent(indent);
            fprintf(output_file, "} %s;\n", node->data.identifier);
            break;

        case NODE_TYPEDEF:
            print_indent(indent);
            fprintf(output_file, "typedef %s %s;\n", node->var_type, node->data.identifier);
            break;

        case NODE_SWITCH:
            print_indent(indent);
            fprintf(output_file, "switch (");
            generate_expression(node->condition);
            fprintf(output_file, ") {\n");
            generate_node(node->cases, indent + 1);
            print_indent(indent);
            fprintf(output_file, "}\n");
            break;

        case NODE_CASE:
            print_indent(indent);
            fprintf(output_file, "case ");
            generate_expression(node->condition);
            fprintf(output_file, ":\n");
            generate_node(node->body, indent + 1);
            print_indent(indent + 1);
            fprintf(output_file, "break;\n");
            break;

        case NODE_DEFAULT_CASE:
            print_indent(indent);
            fprintf(output_file, "default:\n");
            generate_node(node->body, indent + 1);
            print_indent(indent + 1);
            fprintf(output_file, "break;\n");
            break;

        case NODE_ALLOCATION:
            print_indent(indent);
            fprintf(output_file, "%s = (%s*)malloc(", node->data.identifier, node->var_type);
            if (node->left) {
                generate_expression(node->left);
                fprintf(output_file, " * sizeof(%s)", node->var_type);
            } else {
                fprintf(output_file, "sizeof(%s)", node->var_type);
            }
            fprintf(output_file, ");\n");
            break;

        case NODE_DEALLOCATION:
            print_indent(indent);
            fprintf(output_file, "free(%s);\n", node->data.identifier);
            break;
            
        default:
            break;
    }
}

void generate_expression(ASTNode *node) {
    if (!node) return;
    
    switch (node->type) {
        case NODE_BINARY_OP:
            fprintf(output_file, "(");
            generate_expression(node->left);
            fprintf(output_file, " %s ", node->op);
            generate_expression(node->right);
            fprintf(output_file, ")");
            break;
            
        case NODE_UNARY_OP:
            fprintf(output_file, "%s(", node->op);
            generate_expression(node->left);
            fprintf(output_file, ")");
            break;
            
        case NODE_INTEGER:
            fprintf(output_file, "%d", node->data.integer_value);
            break;
            
        case NODE_FLOAT:
            fprintf(output_file, "%f", node->data.float_value);
            break;
            
        case NODE_CHAR:
            fprintf(output_file, "'%c'", node->data.char_value);
            break;
            
        case NODE_STRING:
            fprintf(output_file, "%s", node->data.string_value);
            break;
            
        case NODE_IDENTIFIER:
            fprintf(output_file, "%s", node->data.identifier);
            break;
            
        case NODE_ARRAY_ACCESS:
            fprintf(output_file, "%s[", node->data.identifier);
            generate_expression(node->left);
            fprintf(output_file, "]");
            break;
            
        case NODE_FUNCTION_CALL:
            fprintf(output_file, "%s(", node->data.identifier);
            
            ASTNode *arg = node->arguments;
            while (arg) {
                generate_expression(arg->left);
                if (arg->next) {
                    fprintf(output_file, ", ");
                }
                arg = arg->next;
            }
            
            fprintf(output_file, ")");
            break;

        case NODE_MEMBER_ACCESS:
            fprintf(output_file, "%s%s%s", 
                    node->data.identifier, 
                    node->is_pointer ? "->" : ".",
                    node->member_name);
            break;

        case NODE_ADDRESS_OF:
            fprintf(output_file, "&");
            generate_expression(node->left);
            break;

        case NODE_POINTER_DEREF:
            fprintf(output_file, "*");
            generate_expression(node->left);
            break;
            
        default:
            break;
    }
}

void generate_c_code(ASTNode *root) {
    fprintf(output_file, "int main() {\n");
    generate_node(root, 1);
    fprintf(output_file, "    return 0;\n");
    fprintf(output_file, "}\n");
    
    if (output_file) {
        fclose(output_file);
        output_file = NULL;
    }
}