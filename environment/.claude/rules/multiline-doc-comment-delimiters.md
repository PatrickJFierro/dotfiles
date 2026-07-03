# Separate delimiters from the body in multi-line doc comments

In multi-line docstrings and block comments, put the opening and closing delimiters on their own lines, separated from the comment body by newlines. Do not place text on the same line as a delimiter.

**Avoid:**

```python
def parse_config(path):
    """Load and validate the config file at the given path.

    Returns the parsed config dict."""
    ...
```

**Instead:**

```python
def parse_config(path):
    """
    Load and validate the config file at the given path.

    Returns the parsed config dict.
    """
    ...
```

The same rule applies to multi-line block comments in other languages — keep the `/*` and `*/` (or equivalent) on their own lines, separated from the body.
