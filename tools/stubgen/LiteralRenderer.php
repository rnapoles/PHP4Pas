<?php

declare(strict_types=1);

namespace PhpExt\StubGen;

/** Writes a constant or default value as PHP source. */
final class LiteralRenderer
{
    public function render(mixed $value): string
    {
        if ($value === null) {
            return 'null';
        }
        if (is_array($value)) {
            return $this->renderArray($value);
        }
        return var_export($value, true);
    }

    private function renderArray(array $value): string
    {
        $isList = array_keys($value) === array_keys(array_values($value));
        $items = [];
        foreach ($value as $key => $item) {
            $items[] = ($isList ? '' : $this->render($key) . ' => ') . $this->render($item);
        }
        return '[' . implode(', ', $items) . ']';
    }
}
