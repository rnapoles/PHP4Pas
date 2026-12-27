<?php

declare(strict_types=1);

namespace PhpExt\StubGen;

/** Writes a reflected type. Class names are fully qualified. */
final class TypeRenderer
{
    private const KEYWORDS = ['self', 'static', 'parent'];

    public function render(?\ReflectionType $type): string
    {
        if ($type === null) {
            return '';
        }
        if ($type instanceof \ReflectionNamedType) {
            $name = $this->name($type);
            $nullable = $type->allowsNull() && !in_array($name, ['mixed', 'null'], true);
            return ($nullable ? '?' : '') . $name;
        }
        $separator = $type instanceof \ReflectionUnionType ? '|' : '&';
        return implode($separator, array_map(
            fn (\ReflectionType $member): string => $member instanceof \ReflectionNamedType
                ? $this->name($member)
                : '(' . $this->render($member) . ')',
            $type->getTypes()
        ));
    }

    private function name(\ReflectionNamedType $type): string
    {
        $name = $type->getName();
        return $type->isBuiltin() || in_array($name, self::KEYWORDS, true) ? $name : '\\' . $name;
    }
}
