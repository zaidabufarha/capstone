/// A Bayesian score from 1 to 5. [score] is null ("New") under 3 ratings.
typedef RatingSummary = ({double? score, int count});

typedef UserRatings = ({RatingSummary asCustomer, RatingSummary asTasker});

const noRatings = (score: null, count: 0);
