<?php

declare(strict_types=1);

namespace PhpExt\StubGen;

/** Writes a class or interface with the members it declares itself. */
final class ClassRenderer
{
    public function __construct(
        private FunctionRenderer $functions,
        private TypeRenderer $types,
        private LiteralRenderer $literals
    ) {
    }

    public function render(\ReflectionClass $class): string
    {
        $members = array_filter([
            $this->constants($class),
            $this->properties($class),
            $this->methods($class),
        ]);
        $body = implode("\n", array_map(
            fn (array $lines): string => '    ' . implode("\n    ", $lines) . "\n",
            $members
        ));

        return $this->header($class) . "\n{\n" . $body . "}\n";
    }

    private function header(\ReflectionClass $class): string
    {
        $parent = $class->getParentClass();
        $interfaces = array_map(fn (string $name): string => '\\' . $name, $this->ownInterfaces($class));

        if ($class->isInterface()) {
            return 'interface ' . $class->getShortName()
                . ($interfaces ? ' extends ' . implode(', ', $interfaces) : '');
        }
        $modifier = $class->isFinal() ? 'final ' : ($class->isAbstract() ? 'abstract ' : '');

        return $modifier . 'class ' . $class->getShortName()
            . ($parent ? ' extends \\' . $parent->getName() : '')
            . ($interfaces ? ' implements ' . implode(', ', $interfaces) : '');
    }

    /** Interfaces not already implied by the parent or by another interface. */
    private function ownInterfaces(\ReflectionClass $class): array
    {
        $all = $class->getInterfaceNames();
        $parent = $class->getParentClass();
        $implied = $parent ? $parent->getInterfaceNames() : [];
        foreach ($all as $name) {
            $implied = array_merge($implied, (new \ReflectionClass($name))->getInterfaceNames());
        }
        return array_values(array_diff($all, $implied));
    }

    private function constants(\ReflectionClass $class): array
    {
        $lines = [];
        foreach ($class->getReflectionConstants() as $constant) {
            if ($constant->getDeclaringClass()->getName() !== $class->getName() || $constant->isPrivate()) {
                continue;
            }
            $lines[] = ($constant->isProtected() ? 'protected' : 'public') . ' const '
                . $constant->getName() . ' = ' . $this->literals->render($constant->getValue()) . ';';
        }
        return $lines;
    }

    private function properties(\ReflectionClass $class): array
    {
        $lines = [];
        foreach ($class->getProperties() as $property) {
            if ($property->getDeclaringClass()->getName() !== $class->getName() || $property->isPrivate()) {
                continue;
            }
            $readOnly = method_exists($property, 'isReadOnly') && $property->isReadOnly();
            $type = $this->types->render($property->getType());
            $line = ($property->isProtected() ? 'protected ' : 'public ')
                . ($property->isStatic() ? 'static ' : '')
                . ($readOnly ? 'readonly ' : '')
                . ($type === '' ? '' : $type . ' ')
                . '$' . $property->getName();
            if (!$readOnly && $property->hasDefaultValue()) {
                $line .= ' = ' . $this->literals->render($property->getDefaultValue());
            }
            $lines[] = $line . ';';
        }
        return $lines;
    }

    private function methods(\ReflectionClass $class): array
    {
        $lines = [];
        foreach ($class->getMethods() as $method) {
            // private methods matter only when they forbid instantiation
            if ($method->getDeclaringClass()->getName() !== $class->getName()
                || ($method->isPrivate() && !$method->isConstructor())) {
                continue;
            }
            $abstract = $method->isAbstract() && !$class->isInterface();
            $visibility = $method->isPrivate() ? 'private' : ($method->isProtected() ? 'protected' : 'public');
            $lines[] = ($method->isFinal() ? 'final ' : '') . ($abstract ? 'abstract ' : '')
                . $visibility . ' ' . ($method->isStatic() ? 'static ' : '')
                . $this->functions->signature($method)
                . ($method->isAbstract() ? ';' : ' {}');
        }
        return $lines;
    }
}
