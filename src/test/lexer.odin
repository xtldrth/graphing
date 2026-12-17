
package test

import l "../lexer/"
import "core:fmt"
import "core:testing"

@(test)
parser_test :: proc(t: ^testing.T) {
	input := "f(x) = 2 * x^2 + 3.02"
	tokens := l.parse(input)

	expected_tokens := [?]l.Token {
		l.Token{kind = .Ident, val = "f"},
		l.Token{kind = .LParen},
		l.Token{kind = .Ident, val = "x"},
		l.Token{kind = .RParen},
		l.Token{kind = .Eq},
		l.Token{kind = .Num, val = f64(2.0)},
		l.Token{kind = .Mul},
		l.Token{kind = .Ident, val = "x"},
		l.Token{kind = .Pow},
		l.Token{kind = .Num, val = f64(2.0)},
		l.Token{kind = .Add},
		l.Token{kind = .Num, val = 3.02},
		l.Token{kind = .EOF},
	}
	for &token, i in tokens {
		expected_token := expected_tokens[i]
		testing.expectf(
			t,
			token.kind == expected_token.kind,
			"unexpected token type, \nexpected:\t%v\ngot:\t\t%v",
			expected_token.kind,
			token.kind,
		)
		#partial switch token.kind {
		case .Num, .Ident:
			testing.expectf(
				t,
				token.val == expected_token.val,
				"unexpected token value, \nexpected:\t%s\ngot:\t\t%s",
				expected_token.val,
				token.val,
			)
		}
		l.destroy_token(&token)
	}
	delete(tokens)
}
