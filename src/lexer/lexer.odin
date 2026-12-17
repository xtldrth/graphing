package lexer

import "core:fmt"
import "core:strconv"
import "core:strings"
TokenKind :: enum {
	LParen,
	RParen,
	Add,
	Sub,
	Mul,
	Div,
	Eq,
	Num,
	Ident,
	EOF,
	Pow,
	Unexpected,
}

TokenVal :: union {
	string,
	f64,
}

Token :: struct {
	kind:  TokenKind,
	val:   TokenVal,
	start: int,
	end:   int,
}

Lexer :: struct {
	curr:  int,
	input: string,
}

parse :: proc(input: string) -> [dynamic]Token {
	lexer := Lexer {
		curr  = 0,
		input = input,
	}
	return lexer_parse(&lexer)
}

lexer_parse :: proc(lexer: ^Lexer) -> [dynamic]Token {
	tokens := make([dynamic]Token, 0)
	for {
		token := lexer_get_next_token(lexer)
		if token.kind == .Unexpected {
			return tokens
		}
		append(&tokens, token)
		if token.kind == .EOF {
			return tokens
		}
	}
}

@(private)
lexer_get_next_token :: proc(lexer: ^Lexer) -> Token {
	start := lexer.curr
	curr := lexer_seek(lexer)
	if is_whitespace(curr) {
		return lexer_get_next_token(lexer)
	}
	switch curr {
	case 0:
		return {start = start, end = start, kind = TokenKind.EOF}
	case '(':
		return {start = start, end = lexer.curr, kind = TokenKind.LParen}
	case ')':
		return {start = start, end = lexer.curr, kind = TokenKind.RParen}
	case '+':
		return {start = start, end = lexer.curr, kind = TokenKind.Add}
	case '-':
		return {start = start, end = lexer.curr, kind = TokenKind.Sub}
	case '*':
		return {start = start, end = lexer.curr, kind = TokenKind.Mul}
	case '/':
		return {start = start, end = lexer.curr, kind = TokenKind.Div}
	case '=':
		return {start = start, end = lexer.curr, kind = TokenKind.Eq}
	case '^':
		return {start = start, end = lexer.curr, kind = TokenKind.Pow}
	}
	if is_alpha(curr) {
		for is_alphanumeric(lexer_peek(lexer)) {
			lexer_seek(lexer)
		}
		return {
			start = start,
			end = lexer.curr,
			kind = TokenKind.Ident,
			val = strings.clone(lexer.input[start:lexer.curr]),
		}
	}
	if is_numeric(curr) {
		is_float := false
		for {
			curr := lexer_peek(lexer)
			if curr == '.' {
				if is_float {
					return {start = lexer.curr, end = lexer.curr, kind = TokenKind.Unexpected}
				}
				is_float = true
				lexer_seek(lexer)
				continue
			}
			if !is_numeric(curr) {
				break
			}
			lexer_seek(lexer)
		}
		val, ok := strconv.parse_f64(lexer.input[start:lexer.curr])
		if !ok {
			fmt.panicf("cannot parse float number (%s)\n", lexer.input[start:lexer.curr])
		}
		return {start = start, end = lexer.curr, kind = TokenKind.Num, val = val}
	}

	return {start = start, end = start, kind = TokenKind.Unexpected}

}

// Returns current character and increments `current` index.
// If there is no characters in the string left - returns 0.
@(private)
lexer_seek :: proc(lexer: ^Lexer) -> u8 {
	if lexer.curr >= len(lexer.input) {
		return 0
	}
	defer lexer.curr += 1
	return lexer.input[lexer.curr]
}

// Same as `lexer_seek`, but dosen't increment `current` index.
@(private)
lexer_peek :: proc(lexer: ^Lexer) -> u8 {
	if lexer.curr >= len(lexer.input) {
		return 0
	}
	return lexer.input[lexer.curr]
}

@(private)
is_whitespace :: proc(c: u8) -> bool {
	return c == ' ' || c == '\t' || c == '\n'
}

@(private)
is_alpha :: proc(c: u8) -> bool {
	return c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c == '_'
}

@(private)
is_numeric :: proc(c: u8) -> bool {
	return c >= '0' && c <= '9'
}

@(private)
is_alphanumeric :: proc(c: u8) -> bool {
	return is_alpha(c) || is_numeric(c) || c == '\''
}

destroy_token :: proc(token: ^Token) {
	if token.kind == .Ident {
		#partial switch v in token.val {
		case string:
			delete(v)
		}
	}
}
