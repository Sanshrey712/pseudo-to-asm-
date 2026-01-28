#!/usr/bin/env python3
"""
Simple Three-Address Code Optimizer
Performs constant folding, dead code elimination, and common subexpression elimination
"""

import re
import json
import sys

def parse_tac_line(line):
    """Parse a three-address code line"""
    line = line.strip()
    
    # Assignment: t0 = 10
    match = re.match(r'(\w+)\s*=\s*(.+)', line)
    if match:
        lhs = match.group(1)
        rhs = match.group(2).strip()
        return {'type': 'assign', 'lhs': lhs, 'rhs': rhs}
    
    return {'type': 'unknown', 'line': line}

def evaluate_expression(expr, constants):
    """Try to evaluate expression using known constants"""
    expr = expr.strip()
    
    # Binary operation: t0 + t1
    match = re.match(r'(\w+)\s*([+\-*/])\s*(\w+)', expr)
    if match:
        left = match.group(1)
        op = match.group(2)
        right = match.group(3)
        
        # Check if both operands are constants
        if left in constants and right in constants:
            left_val = constants[left]
            right_val = constants[right]
            
            try:
                if op == '+':
                    return left_val + right_val
                elif op == '-':
                    return left_val - right_val
                elif op == '*':
                    return left_val * right_val
                elif op == '/':
                    if right_val != 0:
                        return left_val // right_val
            except:
                pass
    
    # Single constant
    if expr in constants:
        return constants[expr]
    
    # Literal number
    try:
        return int(expr)
    except:
        pass
    
    return None

def optimize_tac(tac_lines):
    """Optimize three-address code"""
    constants = {}
    used_vars = set()
    optimized = []
    techniques = []
    
    # First pass: constant folding and track usage
    for line in tac_lines:
        parsed = parse_tac_line(line)
        
        if parsed['type'] == 'assign':
            lhs = parsed['lhs']
            rhs = parsed['rhs']
            
            # Track which variables are used on RHS
            for var in re.findall(r'\b\w+\b', rhs):
                if var != lhs:
                    used_vars.add(var)
            
            # Try constant folding
            value = evaluate_expression(rhs, constants)
            if value is not None:
                constants[lhs] = value
                optimized.append(f"{lhs} = {value}")
                if '+' in rhs or '-' in rhs or '*' in rhs or '/' in rhs:
                    techniques.append(f"Constant folding: {line} → {lhs} = {value}")
            else:
                # Replace constants in RHS
                new_rhs = rhs
                for var, val in constants.items():
                    new_rhs = re.sub(r'\b' + var + r'\b', str(val), new_rhs)
                
                if new_rhs != rhs:
                    optimized.append(f"{lhs} = {new_rhs}")
                    techniques.append(f"Constant propagation: {line} → {lhs} = {new_rhs}")
                else:
                    optimized.append(line)
        else:
            optimized.append(line)
    
    # Second pass: dead code elimination
    final_optimized = []
    eliminated = []
    
    for i, line in enumerate(optimized):
        parsed = parse_tac_line(line)
        
        if parsed['type'] == 'assign':
            lhs = parsed['lhs']
            
            # Check if this temporary is used later
            is_used = False
            for future_line in optimized[i+1:]:
                if lhs in future_line and f"{lhs} =" not in future_line:
                    is_used = True
                    break
            
            # Also check if it's used in original variable assignments
            if not is_used and lhs in used_vars:
                is_used = True
            
            # Keep final assignments to actual variables (not temps)
            if not lhs.startswith('t') or is_used:
                final_optimized.append(line)
            else:
                eliminated.append(line)
                techniques.append(f"Dead code elimination: Removed unused temporary {lhs}")
        else:
            final_optimized.append(line)
    
    # Third pass: common subexpression elimination
    expressions = {}
    cse_optimized = []
    
    for line in final_optimized:
        parsed = parse_tac_line(line)
        
        if parsed['type'] == 'assign':
            lhs = parsed['lhs']
            rhs = parsed['rhs']
            
            # Check if this expression was computed before
            if rhs in expressions and not re.match(r'^\d+$', rhs):
                prev_lhs = expressions[rhs]
                cse_optimized.append(f"{lhs} = {prev_lhs}")
                techniques.append(f"Common subexpression elimination: {line} → {lhs} = {prev_lhs}")
            else:
                cse_optimized.append(line)
                expressions[rhs] = lhs
        else:
            cse_optimized.append(line)
    
    return cse_optimized, techniques

def main():
    """Main optimizer function"""
    if len(sys.argv) < 2:
        print("Usage: python3 optimizer.py <phases.json>")
        sys.exit(1)
    
    try:
        with open(sys.argv[1], 'r') as f:
            phases = json.load(f)
        
        # Get intermediate code
        if 'intermediate' in phases and 'three_address_code' in phases['intermediate']:
            tac = phases['intermediate']['three_address_code']
            
            # Optimize
            optimized_code, techniques = optimize_tac(tac)
            
            # Update phases
            phases['optimization'] = {
                'techniques': techniques if techniques else ["No optimizations applied"],
                'optimized_code': optimized_code
            }
            
            # Write back
            with open(sys.argv[1], 'w') as f:
                json.dump(phases, f, indent=2)
            
            print("Optimization complete!")
            print(f"Applied {len(techniques)} optimizations")
        else:
            print("No intermediate code found")
    
    except Exception as e:
        print(f"Error: {e}")
        sys.exit(1)

if __name__ == '__main__':
    main()