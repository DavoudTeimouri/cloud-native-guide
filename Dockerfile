FROM python:3.11-slim

WORKDIR /app

RUN pip install --no-cache-dir \
    pyyaml==6.0.2 \
    ansible-core==2.16.5 \
    mkdocs \
    markdownlint-cli2

COPY . .

CMD ["python3", "tests/test_repo_tools.py"]
