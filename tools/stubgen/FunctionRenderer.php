<?php

declare(strict_types=1);

namespace PhpExt\StubGen;

/** Writes the signature of a function or method. */
final class FunctionRenderer
{
    public function __construct(private TypeRenderer $types, private LiteralRenderer $literals)
    {
    }

    /** "function name(...): type", without modifiers or body. */
    public function signature(\ReflectionFunctionAbstract $function): string
    {
        $parameters = array_map(
            fn (\ReflectionParameter $parameter): string => $this->parameter($parameter),
            $function->getParameters()
        );
        $returns = $function->getReturnType();
        if ($returns === null && method_exists($function, 'getTentativeReturnType')) {
            $returns = $function->getTentativeReturnType();
        }
        $suffix = $this->types->render($returns);

        return 'function ' . ($function->returnsReference() ? '&' : '') . $function->getShortName()
            . '(' . implode(', ', $parameters) . ')' . ($suffix === '' ? '' : ': ' . $suffix);
    }

    private function parameter(\ReflectionParameter $parameter): string
    {
        $type = $this->types->render($parameter->getType());
        $text = ($type === '' ? '' : $type . ' ')
            . ($parameter->isPassedByReference() ? '&' : '')
            . ($parameter->isVariadic() ? '...' : '')
            . '$' . $parameter->getName();

        if ($parameter->isOptional() && !$parameter->isVariadic()) {
            $text .= ' = ' . $this->defaultValue($parameter);
        }
        return $text;
    }

    private function defaultValue(\ReflectionParameter $parameter): string
    {
        try {
            if ($parameter->isDefaultValueAvailable()) {
                if ($parameter->isDefaultValueConstant()) {
                    $name = (string) $parameter->getDefaultValueConstantName();
                    return preg_match('/^(self|static|parent)::/', $name) ? $name : '\\' . $name;
                }
                return $this->literals->render($parameter->getDefaultValue());
            }
        } catch (\Throwable) {
            // the extension declares a default that PHP cannot evaluate
        }
        return 'null /* unknown default */';
    }
}
