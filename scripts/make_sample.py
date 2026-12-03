"""Build the small OULAD sample that CI runs against.

Reads the seven raw CSVs in data/raw/ and writes the rows for one module (AAA)
to data/sample/, with the same file names and columns.

Every column is read as text (all_varchar) so the source quirks survive
untouched: '?' for missing values, imd_band written as '10-20' and '10-20%',
and so on. Staging models must handle those in CI exactly as on the full data.

Run from the project root:  .venv\\Scripts\\python.exe scripts\\make_sample.py
"""

from pathlib import Path

import duckdb

MODULE = "AAA"
RAW = Path("data/raw")
SAMPLE = Path("data/sample")

# Files with a code_module column: filter on it directly.
FILTER_ON_MODULE = [
    "courses",
    "assessments",
    "vle",
    "studentInfo",
    "studentRegistration",
    "studentVle",
]


def read(name: str) -> str:
    return f"read_csv('{(RAW / name).with_suffix('.csv').as_posix()}', header=true, all_varchar=true)"


def write(con: duckdb.DuckDBPyConnection, name: str, query: str) -> int:
    out = (SAMPLE / name).with_suffix(".csv").as_posix()
    con.execute(f"copy ({query}) to '{out}' (header, force_quote *)")
    return con.execute(f"select count(*) from read_csv('{out}', header=true, all_varchar=true)").fetchall()[0][0]


def main() -> None:
    SAMPLE.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect()

    for name in FILTER_ON_MODULE:
        n = write(con, name, f"select * from {read(name)} where code_module = '{MODULE}'")
        print(f"{name + '.csv':28}{n:>10,}")

    # studentAssessment has no code_module, so keep the submissions for this
    # module's assessments only (a semi join, which cannot duplicate rows).
    n = write(
        con,
        "studentAssessment",
        f"""
        select sa.*
        from {read('studentAssessment')} as sa
        where sa.id_assessment in (
            select id_assessment from {read('assessments')} where code_module = '{MODULE}'
        )
        """,
    )
    print(f"{'studentAssessment.csv':28}{n:>10,}")


if __name__ == "__main__":
    main()
