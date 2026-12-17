package test

import ast "../ast/"
import l "../lexer/"
import "core:testing"

@(test)
expr_to_string_test :: proc(t: ^testing.T) {
	lhs_term := ast.Expr(ast.Term(1.0))
	lhs := ast.Expr(ast.UnLOp{op = .Minus, expr = &lhs_term})
	rhs_lhs_term := ast.Expr(ast.Term(2.3))
	rhs_rhs_term := ast.Expr(ast.Term("x"))
	rhs := ast.Expr(ast.BinOp{op = .Add, lhs = &rhs_lhs_term, rhs = &rhs_rhs_term})
	expr := ast.Expr(ast.BinOp{lhs = &lhs, rhs = &rhs, op = .Mul})
	expr_str := ast.expr_to_string(&expr)
	expected_expr_str :: "(* (- 1.00) (+ 2.30 x))"
	testing.expectf(
		t,
		expr_str == expected_expr_str,
		"expression to string failed\nexpected:\n%s\ngot:\n%s",
		expected_expr_str,
		expr_str,
	)
	delete(expr_str)
}

@(test)
ast_build_test :: proc(t: ^testing.T) {
	// context.assertion_failure_proc = trace.assertion_failure_proc
	test_data :: struct {
		name:            string,
		input:           string,
		expected_string: string,
	}
	tests := []test_data {
		{
			name = "basic expression",
			input = "-1 * (2.30 + x)",
			expected_string = "(* (- 1.00) (+ 2.30 x))",
		},
		{
			name = "exponent basic expression",
			input = "-1 * (2.30 * 3 + x^2^2)",
			expected_string = "(* (- 1.00) (+ (* 2.30 3.00) (^ x (^ 2.00 2.00))))",
		},
		{name = "single number", input = "42", expected_string = "42.00"},
		{name = "single identifier", input = "variable", expected_string = "variable"},
		{name = "simple addition", input = "1 + 2", expected_string = "(+ 1.00 2.00)"},
		{name = "simple subtraction", input = "10 - 3", expected_string = "(- 10.00 3.00)"},
		{
			name = "left associative subtraction",
			input = "10 - 3 - 2",
			expected_string = "(- (- 10.00 3.00) 2.00)",
		},
		{
			name = "left associative division",
			input = "24 / 4 / 2",
			expected_string = "(/ (/ 24.00 4.00) 2.00)",
		},
		{
			name = "mixed addition and subtraction",
			input = "10 - 3 + 2",
			expected_string = "(+ (- 10.00 3.00) 2.00)",
		},
		{
			name = "multiplication precedence",
			input = "1 + 2 * 3",
			expected_string = "(+ 1.00 (* 2.00 3.00))",
		},
		{
			name = "division precedence",
			input = "10 + 20 / 5",
			expected_string = "(+ 10.00 (/ 20.00 5.00))",
		},
		{
			name = "mixed multiplication and division",
			input = "12 / 3 * 2",
			expected_string = "(* (/ 12.00 3.00) 2.00)",
		},
		{
			name = "multiple precedence levels",
			input = "2 + 3 * 4 - 5 / 2",
			expected_string = "(- (+ 2.00 (* 3.00 4.00)) (/ 5.00 2.00))",
		},
		{
			name = "simple parentheses",
			input = "(1 + 2) * 3",
			expected_string = "(* (+ 1.00 2.00) 3.00)",
		},
		{
			name = "nested parentheses",
			input = "((1 + 2) * (3 - 4))",
			expected_string = "(* (+ 1.00 2.00) (- 3.00 4.00))",
		},
		{
			name = "nested arithmetic",
			input = "2 * (3 + (4 * 5))",
			expected_string = "(* 2.00 (+ 3.00 (* 4.00 5.00)))",
		},
		{name = "simple unary minus", input = "-5", expected_string = "(- 5.00)"},
		{name = "unary minus with identifier", input = "-x", expected_string = "(- x)"},
		{name = "multiple unary minuses", input = "--5", expected_string = "(- (- 5.00))"},
		{
			name = "unary minus after multiplication",
			input = "2 * -3",
			expected_string = "(* 2.00 (- 3.00))",
		},
		{
			name = "unary minus after division",
			input = "10 / -2",
			expected_string = "(/ 10.00 (- 2.00))",
		},
		{
			name = "unary minus with parentheses",
			input = "-(2 + 3)",
			expected_string = "(- (+ 2.00 3.00))",
		},
		{
			name = "unary minus inside parentheses",
			input = "2 * (-3 + 4)",
			expected_string = "(* 2.00 (+ (- 3.00) 4.00))",
		},
		{name = "simple power", input = "2 ^ 3", expected_string = "(^ 2.00 3.00)"},
		{
			name = "right associative power",
			input = "2 ^ 3 ^ 4",
			expected_string = "(^ 2.00 (^ 3.00 4.00))",
		},
		{
			name = "left grouped power",
			input = "(2 ^ 3) ^ 4",
			expected_string = "(^ (^ 2.00 3.00) 4.00)",
		},
		{
			name = "power precedence over multiplication",
			input = "2 * 3 ^ 4",
			expected_string = "(* 2.00 (^ 3.00 4.00))",
		},
		{name = "power with identifiers", input = "x ^ y ^ z", expected_string = "(^ x (^ y z))"},
		{
			name = "power precedence over unary minus",
			input = "-2 ^ 2",
			expected_string = "(- (^ 2.00 2.00))",
		},
		{
			name = "unary minus before parenthesized power",
			input = "-(2 ^ 2)",
			expected_string = "(- (^ 2.00 2.00))",
		},
		{
			name = "unary minus inside power",
			input = "(-2) ^ 2",
			expected_string = "(^ (- 2.00) 2.00)",
		},
		{name = "negative exponent", input = "2 ^ -3", expected_string = "(^ 2.00 (- 3.00))"},
		{
			name = "unary minus with power and multiplication",
			input = "-2 * 3 ^ 2",
			expected_string = "(* (- 2.00) (^ 3.00 2.00))",
		},
		{
			name = "multiple negative exponents",
			input = "2 ^ -3 ^ -4",
			expected_string = "(^ 2.00 (- (^ 3.00 (- 4.00))))",
		},
		{
			name = "complex expression with variables",
			input = "x * -y ^ 2 + z",
			expected_string = "(+ (* x (- (^ y 2.00))) z)",
		},
		{
			name = "complex nested expression",
			input = "-(x + 2) * (y - 3) ^ 2",
			expected_string = "(* (- (+ x 2.00)) (^ (- y 3.00) 2.00))",
		},
		{
			name = "complex expression with all binary operators",
			input = "x + y * z ^ 2 - 10 / -5",
			expected_string = "(- (+ x (* y (^ z 2.00))) (/ 10.00 (- 5.00)))",
		},
	}
	for test in tests {
		proc(test: test_data, t: ^testing.T) {
			tokens := l.parse(test.input)
			defer delete(tokens)
			ast_ := ast.build(tokens[:])
			defer ast.ast_destory(ast_)
			expr_str := ast.expr_to_string(ast_)
			defer delete(expr_str)
			testing.expectf(
				t,
				expr_str == test.expected_string,
				"\n\nNAME: %s\nERROR: expression to string failed\nINPUT:\n%s\nEXPECTED:\n%s\nGOT:\n%s",
				test.name,
				test.input,
				test.expected_string,
				expr_str,
			)
			for &token in tokens {
				l.destroy_token(&token)
			}

		}(test, t)
	}
}
