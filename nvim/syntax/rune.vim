" Rune (https://rune-rs.github.io)
if exists("b:current_syntax")
  finish
endif

syntax case match
syntax iskeyword @,48-57,_

" Names
syntax match runeFunctionCall /\<\h\w*\ze\s*(/
syntax match runeModule /\<\h\w*\ze::/
syntax match runeType /\<\u\w*\>/
syntax match runeConstant /\<\u[A-Z0-9_]\+\>/
syntax match runeMacroCall /\<\h\w*!\ze\s*[(\[{]/
syntax match runeLabel /'\h\w*/

" Keywords
syntax keyword runeConditional if else match select
syntax keyword runeRepeat for while loop in
syntax keyword runeControlFlow break continue return yield await
syntax keyword runeWordOperator as is not
syntax keyword runeDeclaration fn let const struct enum impl mod macro
syntax keyword runeImport use
syntax keyword runeModifier pub async move mut static
syntax keyword runePath self Self super crate
syntax keyword runeBoolean true false
syntax keyword runeVariant Some None Ok Err

" Operators
syntax match runeOperator /[-+%^=!&|<>*/?]/
syntax match runeOperator /\.\.=\?/
syntax match runeOperator /[-=]>/

" Numbers
syntax match runeNumber /\<\d[0-9_]*\%([iu]\%(8\|16\|32\|64\|size\)\)\?\>/
syntax match runeNumber /\<0x[0-9a-fA-F_]\+\%([iu]\%(8\|16\|32\|64\|size\)\)\?\>/
syntax match runeNumber /\<0o[0-7_]\+\%([iu]\%(8\|16\|32\|64\|size\)\)\?\>/
syntax match runeNumber /\<0b[01_]\+\%([iu]\%(8\|16\|32\|64\|size\)\)\?\>/
syntax match runeFloat /\<\d[0-9_]*\.\d[0-9_]*\%([eE][-+]\?\d[0-9_]*\)\?\%(f32\|f64\)\?\>/
syntax match runeFloat /\<\d[0-9_]*[eE][-+]\?\d[0-9_]*\%(f32\|f64\)\?\>/
syntax match runeFloat /\<\d[0-9_]*\%(f32\|f64\)\>/

" Strings and templates
syntax match runeEscape /\\\%([nrt0'"\\]\|x\x\{2}\|u{\x\{1,6}}\|$\)/ contained
syntax match runeTemplateEscape /\\\%([nrt0'"\\`$]\|x\x\{2}\|u{\x\{1,6}}\|$\)/ contained
syntax match runeCharacter /b\?'\%([^'\\]\|\\\%([nrt0'"\\]\|x\x\{2}\|u{\x\{1,6}}\)\)'/ contains=runeEscape
syntax region runeString start=/\<b"/ start=/"/ skip=/\\\\\|\\"/ end=/"/ contains=runeEscape,@Spell
syntax region runeTemplate start=/`/ skip=/\\\\\|\\`/ end=/`/ contains=runeTemplateEscape,runeInterpolation,@Spell
syntax region runeInterpolation matchgroup=runeInterpolationDelimiter start=/\${/ end=/}/ contained contains=TOP
" Keeps a brace inside an interpolation from ending it
syntax region runeBraces start=/{/ end=/}/ transparent contains=TOP

" Attributes
syntax region runeAttribute start=/#!\?\[/ end=/\]/ contains=runeString

" Comments
syntax keyword runeTodo TODO FIXME XXX NOTE contained
syntax match runeComment `//.*$` contains=runeTodo,@Spell
syntax match runeDocComment `//[/!].*$` contains=runeTodo,@Spell
syntax region runeComment start=`/\*` end=`\*/` contains=runeComment,runeTodo,@Spell
syntax match runeShebang /\%^#!\[\@!.*$/

syntax sync minlines=200

highlight default link runeFunctionCall Function
highlight default link runeModule Include
highlight default link runeType Type
highlight default link runeConstant Constant
highlight default link runeMacroCall Macro
highlight default link runeLabel Label
highlight default link runeConditional Conditional
highlight default link runeRepeat Repeat
highlight default link runeControlFlow Statement
highlight default link runeWordOperator Operator
highlight default link runeDeclaration Keyword
highlight default link runeImport Include
highlight default link runeModifier StorageClass
highlight default link runePath Identifier
highlight default link runeBoolean Boolean
highlight default link runeVariant Constant
highlight default link runeOperator Operator
highlight default link runeNumber Number
highlight default link runeFloat Float
highlight default link runeEscape SpecialChar
highlight default link runeTemplateEscape SpecialChar
highlight default link runeCharacter Character
highlight default link runeString String
highlight default link runeTemplate String
highlight default link runeInterpolationDelimiter Special
highlight default link runeAttribute PreProc
highlight default link runeTodo Todo
highlight default link runeComment Comment
highlight default link runeDocComment SpecialComment
highlight default link runeShebang Comment

let b:current_syntax = "rune"
