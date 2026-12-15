// Command psmodel generates the models of the cars of the PowerShell
// implementation of GBT from the models of the Go cars.
//
// The model of a car defines the colors, formatting and text of its elements
// with the chains of settings and their defaults. Generating it keeps the
// settings of both implementations the same. The generated function of a car
// reads the variables the Go code uses (e.g. $defaultRootBg) from the scope of
// its caller.
//
//	go run ./tools/psmodel -o sources/gbts/car/_models.ps1
package main

import (
	"bytes"
	"flag"
	"fmt"
	"go/ast"
	"go/parser"
	"go/token"
	"io"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"unicode"
)

// Fields of the model element in the order of the output.
var fields = []string{"Bg", "Fg", "Fm", "Text"}

// car is a parsed Go car.
type car struct {
	name     string
	elements map[string]map[string]string
}

// psString returns the PowerShell expression of the string.
func psString(s string) string {
	var parts []string
	var lit strings.Builder

	flush := func() {
		if lit.Len() > 0 {
			parts = append(parts, "'"+strings.ReplaceAll(lit.String(), "'", "''")+"'")
			lit.Reset()
		}
	}

	for _, r := range s {
		switch {
		case r > 0xffff:
			flush()
			parts = append(parts, fmt.Sprintf("[char]::ConvertFromUtf32(0x%X)", r))
		case r < 0x20 || r > 0x7e:
			flush()
			parts = append(parts, fmt.Sprintf("[char]0x%X", r))
		default:
			lit.WriteRune(r)
		}
	}

	flush()

	switch {
	case len(parts) == 0:
		return "''"
	case len(parts) == 1 && strings.HasPrefix(parts[0], "'"):
		return parts[0]
	default:
		// Start with a string so the chars are concatenated as strings
		return "(''" + " + " + strings.Join(parts, " + ") + ")"
	}
}

// sprintf converts fmt.Sprintf with %s verbs only.
func sprintf(call *ast.CallExpr, conv func(ast.Expr) (string, error)) (string, error) {
	lit, ok := call.Args[0].(*ast.BasicLit)
	if !ok {
		return "", fmt.Errorf("unsupported format of fmt.Sprintf")
	}

	format, err := strconv.Unquote(lit.Value)
	if err != nil {
		return "", err
	}

	chunks := strings.Split(format, "%s")

	if len(chunks)-1 != len(call.Args)-1 || strings.Contains(format, "%%") {
		return "", fmt.Errorf("unsupported format %q of fmt.Sprintf", format)
	}

	parts := []string{"''"}

	for i, chunk := range chunks {
		if chunk != "" {
			parts = append(parts, psString(chunk))
		}

		if i < len(chunks)-1 {
			arg, err := conv(call.Args[i+1])
			if err != nil {
				return "", err
			}

			parts = append(parts, arg)
		}
	}

	return "(" + strings.Join(parts, " + ") + ")", nil
}

// psVars maps the Go variables which are automatic variables in PowerShell.
var psVars = map[string]string{
	"profile": "awsProfile",
}

// psVar returns the name of the PowerShell variable.
func psVar(name string) string {
	if n, ok := psVars[name]; ok {
		return "$" + n
	}

	return "$" + name
}

// expr converts the Go expression into the PowerShell expression.
func expr(e ast.Expr) (string, error) {
	switch v := e.(type) {
	case *ast.BasicLit:
		if v.Kind != token.STRING {
			return "", fmt.Errorf("unsupported literal %s", v.Value)
		}

		s, err := strconv.Unquote(v.Value)
		if err != nil {
			return "", err
		}

		return psString(s), nil
	case *ast.Ident:
		return psVar(v.Name), nil
	case *ast.SelectorExpr:
		// E.g. contextInfo.cluster
		if x, ok := v.X.(*ast.Ident); ok {
			return fmt.Sprintf("%s.%s", psVar(x.Name), v.Sel.Name), nil
		}
	case *ast.CallExpr:
		return call(v)
	}

	return "", fmt.Errorf("unsupported expression %T", e)
}

// call converts the Go function call into the PowerShell expression.
func call(v *ast.CallExpr) (string, error) {
	sel, ok := v.Fun.(*ast.SelectorExpr)
	if !ok {
		return "", fmt.Errorf("unsupported function call")
	}

	recv, isIdent := sel.X.(*ast.Ident)

	switch {
	case isIdent && recv.Name == "c" && sel.Sel.Name == "Setting" && len(v.Args) == 2:
		key, err := expr(v.Args[0])
		if err != nil {
			return "", err
		}

		fallback, err := expr(v.Args[1])
		if err != nil {
			return "", err
		}

		return fmt.Sprintf("(GbtSetting %s %s)", key, fallback), nil
	case isIdent && recv.Name == "c" && len(v.Args) == 0:
		// Method of the car, e.g. c.getDir(), is computed by the car into a
		// variable of the same name
		return "$" + sel.Sel.Name, nil
	case isIdent && recv.Name == "fmt" && sel.Sel.Name == "Sprintf":
		return sprintf(v, expr)
	case isIdent && recv.Name == "path" && sel.Sel.Name == "Base" && len(v.Args) == 1:
		arg, err := expr(v.Args[0])
		if err != nil {
			return "", err
		}

		return fmt.Sprintf("(GbtBaseName %s)", arg), nil
	case sel.Sel.Name == "Format" && len(v.Args) == 1:
		// tnow().Format(layout)
		if inner, ok := sel.X.(*ast.CallExpr); ok {
			if fn, ok := inner.Fun.(*ast.Ident); ok && fn.Name == "tnow" {
				layout, err := expr(v.Args[0])
				if err != nil {
					return "", err
				}

				return fmt.Sprintf("(GbtFormatTime %s $now)", layout), nil
			}
		}
	}

	return "", fmt.Errorf("unsupported function call %s", sel.Sel.Name)
}

// parseCar returns the model of the car from the Go source file.
func parseCar(name, file string) (*car, error) {
	fset := token.NewFileSet()

	f, err := parser.ParseFile(fset, file, nil, 0)
	if err != nil {
		return nil, err
	}

	c := &car{name: name, elements: map[string]map[string]string{}}

	var parseErr error

	ast.Inspect(f, func(n ast.Node) bool {
		as, ok := n.(*ast.AssignStmt)
		if !ok || parseErr != nil {
			return true
		}

		sel, ok := as.Lhs[0].(*ast.SelectorExpr)
		if !ok || sel.Sel.Name != "Model" {
			return true
		}

		lit, ok := as.Rhs[0].(*ast.CompositeLit)
		if !ok {
			parseErr = fmt.Errorf("%s: the model isn't a composite literal", file)

			return false
		}

		for _, elt := range lit.Elts {
			kv := elt.(*ast.KeyValueExpr)

			key, err := strconv.Unquote(kv.Key.(*ast.BasicLit).Value)
			if err != nil {
				parseErr = err

				return false
			}

			element := map[string]string{}

			for _, fe := range kv.Value.(*ast.CompositeLit).Elts {
				fkv := fe.(*ast.KeyValueExpr)
				field := fkv.Key.(*ast.Ident).Name

				val, err := expr(fkv.Value)
				if err != nil {
					parseErr = fmt.Errorf("%s: %s.%s: %w", file, key, field, err)

					return false
				}

				element[field] = val
			}

			c.elements[key] = element
		}

		return false
	})

	if parseErr != nil {
		return nil, parseErr
	}

	if len(c.elements) == 0 {
		return nil, fmt.Errorf("%s: no model found", file)
	}

	return c, nil
}

// osSymbols returns the PowerShell code of the symbols of the Os car.
func osSymbols(file string) (string, error) {
	fset := token.NewFileSet()

	f, err := parser.ParseFile(fset, file, nil, 0)
	if err != nil {
		return "", err
	}

	lines := map[string]string{}

	for _, decl := range f.Decls {
		gd, ok := decl.(*ast.GenDecl)
		if !ok {
			continue
		}

		for _, spec := range gd.Specs {
			vs, ok := spec.(*ast.ValueSpec)
			if !ok || vs.Names[0].Name != "symbols" {
				continue
			}

			for _, elt := range vs.Values[0].(*ast.CompositeLit).Elts {
				kv := elt.(*ast.KeyValueExpr)
				name, _ := strconv.Unquote(kv.Key.(*ast.BasicLit).Value)
				vals := map[string]string{}

				for _, fe := range kv.Value.(*ast.CompositeLit).Elts {
					fkv := fe.(*ast.KeyValueExpr)

					val, err := expr(fkv.Value)
					if err != nil {
						return "", err
					}

					vals[fkv.Key.(*ast.Ident).Name] = val
				}

				lines[name] = fmt.Sprintf("    '%s' = @{ Icon = %s; Color = %s }\n", name, vals["icon"], vals["color"])
			}
		}
	}

	if len(lines) == 0 {
		return "", fmt.Errorf("%s: no symbols found", file)
	}

	names := make([]string, 0, len(lines))

	for name := range lines {
		names = append(names, name)
	}

	sort.Strings(names)

	var b strings.Builder

	b.WriteString("\n$script:GbtOsSymbols = @{\n")

	for _, name := range names {
		b.WriteString(lines[name])
	}

	b.WriteString("}\n")

	return b.String(), nil
}

// funcName returns the name of the PowerShell model function of the car.
func funcName(name string) string {
	r := []rune(name)
	r[0] = unicode.ToUpper(r[0])

	return "GbtModel" + string(r)
}

// Generate returns the PowerShell code of the models of the cars.
func Generate(root string) ([]byte, error) {
	files, err := filepath.Glob(filepath.Join(root, "pkg", "cars", "*", "main.go"))
	if err != nil {
		return nil, err
	}

	if len(files) == 0 {
		return nil, fmt.Errorf("no cars found in %q", root)
	}

	sort.Strings(files)

	var b bytes.Buffer

	b.WriteString("# Code generated by tools/psmodel from the Go cars. DO NOT EDIT.\n")
	b.WriteString("#\n# The functions read the variables of the car from the scope of their caller.\n")
	b.WriteString("# PSScriptAnalyzer can't see that so the variables seem to be undefined.\n")

	for _, file := range files {
		c, err := parseCar(filepath.Base(filepath.Dir(file)), file)
		if err != nil {
			return nil, err
		}

		fmt.Fprintf(&b, "\nfunction %s {\n    @{\n", funcName(c.name))

		names := make([]string, 0, len(c.elements))

		for name := range c.elements {
			names = append(names, name)
		}

		sort.Strings(names)

		for _, name := range names {
			fmt.Fprintf(&b, "        '%s' = @{\n", name)

			for _, field := range fields {
				if val, ok := c.elements[name][field]; ok {
					fmt.Fprintf(&b, "            %s = %s\n", field, val)
				}
			}

			b.WriteString("        }\n")
		}

		b.WriteString("    }\n}\n")
	}

	symbols, err := osSymbols(filepath.Join(root, "pkg", "cars", "os", "main.go"))
	if err != nil {
		return nil, err
	}

	b.WriteString(symbols)

	return b.Bytes(), nil
}

func run(args []string, stdout, stderr io.Writer) int {
	fs := flag.NewFlagSet(args[0], flag.ContinueOnError)
	fs.SetOutput(stderr)

	root := fs.String("root", ".", "root directory of the repository")
	out := fs.String("o", "", "output file (default stdout)")

	if err := fs.Parse(args[1:]); err != nil {
		return 2
	}

	data, err := Generate(*root)
	if err != nil {
		_, _ = fmt.Fprintln(stderr, err)

		return 1
	}

	if *out == "" {
		_, err = stdout.Write(data)
	} else {
		err = os.WriteFile(*out, data, 0o644)
	}

	if err != nil {
		_, _ = fmt.Fprintln(stderr, err)

		return 1
	}

	return 0
}

func main() {
	os.Exit(run(os.Args, os.Stdout, os.Stderr))
}
