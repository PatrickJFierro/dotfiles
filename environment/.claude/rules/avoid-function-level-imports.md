# Avoid function-level imports

Put imports at module level. Only move an import inside a function when it is strictly necessary to break a circular import (or to defer a genuinely expensive/optional dependency). Do not add a local import for a symbol that is already imported at the top of the module.

**Avoid:**

```python
def test_list_cache_populated(self):
    from jobseeker_evaluation.models.interview_review_list_cache import (
        InterviewReviewListCache,
    )

    InterviewReviewListCache.objects.filter(...).update(...)
```

**Instead:**

```python
from jobseeker_evaluation.models.interview_review_list_cache import (
    InterviewReviewListCache,
)


def test_list_cache_populated(self):
    InterviewReviewListCache.objects.filter(...).update(...)
```

When a function-level import genuinely is required to avoid a circular import, add a brief comment saying so.
