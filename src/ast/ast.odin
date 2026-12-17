package ast

import l "../lexer/"
import "core:fmt"
import "core:strings"

Val :: union {
	f64,
	string,
	l.TokenKind,
}

Expr :: union {
	BinOp,
	UnLOp,
	FnDecl,
	VarDecl,
	Term,
}


Term :: union {
	string,
	f64,
}

BinOpKind :: enum {
	Add,
	Sub,
	Mul,
	Div,
	Pow,
}

BinOp :: struct {
	rhs, lhs: ^Expr,
	op:       BinOpKind,
}

UnOpKind :: enum {
	Minus,
}

UnLOp :: struct {
	expr: ^Expr,
	op:   UnOpKind,
}

VarDecl :: struct {
	ident: string,
	expr:  ^Expr,
}

FnDecl :: struct {
	ident: string,
	args:  []string,
	expr:  ^Expr,
}

AstBuilder :: struct {
	input: []l.Token,
	curr:  int,
}

build :: proc(tokens: []l.Token) -> ^Expr {
	builder := AstBuilder{tokens, 0}
	return builder_build_expr(&builder)
}

@(private)
builder_seek :: proc(builder: ^AstBuilder) -> l.Token {
	if builder.curr >= len(builder.input) {
		return builder.input[len(builder.input) - 1]
	}
	defer builder.curr += 1
	return builder.input[builder.curr]
}

@(private)
builder_peek :: proc(builder: ^AstBuilder) -> l.Token {
	if builder.curr >= len(builder.input) {
		return builder.input[len(builder.input) - 1]
	}
	return builder.input[builder.curr]
}

@(private)
builder_eat :: proc(ast_builder: ^AstBuilder, kind: l.TokenKind) -> bool {
	return builder_seek(ast_builder).kind == kind
}

@(private)
token_kind_to_bin_op_kind :: #partial [l.TokenKind]BinOpKind {
	.Add = .Add,
	.Sub = .Sub,
	.Mul = .Mul,
	.Div = .Div,
	.Pow = .Pow,
}

new_bin_expr :: proc(lhs: ^Expr, op_token_kind: l.TokenKind, rhs: ^Expr) -> ^Expr {
	new_node := new(Expr)
	ops := token_kind_to_bin_op_kind
	new_node^ = BinOp {
		lhs = lhs,
		rhs = rhs,
		op  = ops[op_token_kind],
	}
	return new_node
}

@(private)
builder_build_expr :: proc(ast_builder: ^AstBuilder) -> ^Expr {
	node := builder_term(ast_builder)
	for {
		token := builder_peek(ast_builder)
		if token.kind != .Add && token.kind != .Sub {
			break
		}
		builder_seek(ast_builder)
		node = new_bin_expr(node, token.kind, builder_term(ast_builder))
	}
	return node

}

@(private)
builder_term :: proc(ast_builder: ^AstBuilder) -> ^Expr {
	node := builder_unary(ast_builder)
	for {
		token := builder_peek(ast_builder)
		if token.kind != .Mul && token.kind != .Div {
			break
		}
		builder_seek(ast_builder)
		node = new_bin_expr(node, token.kind, builder_unary(ast_builder))
	}
	return node
}

@(private)
builder_unary :: proc(ast_builder: ^AstBuilder) -> ^Expr {
	token := builder_peek(ast_builder)
	if token.kind == .Sub {
		expr := new(Expr)
		builder_seek(ast_builder)
		rhs := builder_unary(ast_builder)
		expr^ = UnLOp {
			expr = rhs,
			op   = .Minus,
		}
		return expr
	}
	return builder_power(ast_builder)
}

@(private)
builder_power :: proc(ast_builder: ^AstBuilder) -> ^Expr {
	node := builder_primary(ast_builder)
	token := builder_peek(ast_builder)
	if token.kind == .Pow {
		builder_seek(ast_builder)
		rhs := builder_unary(ast_builder)
		return new_bin_expr(node, token.kind, rhs)
	}
	return node
}

@(private)
builder_primary :: proc(ast_builder: ^AstBuilder) -> ^Expr {
	token := builder_seek(ast_builder)
	if token.kind == .LParen {
		expr := builder_build_expr(ast_builder)
		builder_eat(ast_builder, .RParen)
		return expr
	}

	expr := new(Expr)
	#partial switch token.kind {
	case .Ident, .Num:
		#partial switch v in token.val {
		case string:
			expr^ = Term(strings.clone(v))
		case f64:
			expr^ = Term(v)
		}
	}
	return expr

}

ast_destory :: proc(ast: ^Expr) {
	defer free(ast)
	switch e in ast {
	case Term:
		switch v in e {
		case string:
			delete(v)
		case f64:
			return
		}
	case BinOp:
		ast_destory(e.lhs)
		ast_destory(e.rhs)
	case UnLOp:
		ast_destory(e.expr)
	case FnDecl:
		ast_destory(e.expr)
		for arg in e.args {
			delete(arg)
		}
		delete(e.args)
		delete(e.ident)
	case VarDecl:
		ast_destory(e.expr)
		delete(e.ident)
	}
}

expr_to_string :: proc(expr: ^Expr) -> string {
	b := strings.Builder{}
	strings.builder_init(&b)
	expr_to_string_with_string_builder(&b, expr)
	result := strings.clone(strings.to_string(b))
	strings.builder_destroy(&b)
	return result
}

expr_to_string_with_string_builder :: proc(b: ^strings.Builder, expr: ^Expr) {
	#partial switch e in expr {
	case Term:
		switch t in e {
		case string:
			strings.write_string(b, t)
		case f64:
			n := fmt.aprintf("%.02f", t)
			strings.write_string(b, n)
			delete(n)
		}
	case BinOp:
		strings.write_byte(b, '(')
		switch e.op {
		case .Add:
			strings.write_byte(b, '+')
		case .Sub:
			strings.write_byte(b, '-')
		case .Mul:
			strings.write_byte(b, '*')
		case .Div:
			strings.write_byte(b, '/')
		case .Pow:
			strings.write_byte(b, '^')
		}
		strings.write_byte(b, ' ')
		expr_to_string_with_string_builder(b, e.lhs)
		strings.write_byte(b, ' ')
		expr_to_string_with_string_builder(b, e.rhs)
		strings.write_byte(b, ')')
	case UnLOp:
		strings.write_byte(b, '(')
		switch e.op {
		case .Minus:
			strings.write_byte(b, '-')
		}
		strings.write_byte(b, ' ')
		expr_to_string_with_string_builder(b, e.expr)
		strings.write_byte(b, ')')
	case:
		fmt.panicf("%v is not implemented", e)
	}
}
