#!/usr/bin/env python3
import json
import os
import sys
from pymongo import MongoClient


def main() -> int:
    mongo_cs = os.environ.get("MONGO_CS")
    db_name = os.environ.get("MONGO_DB_NAME")
    collection_name = os.environ.get("MONGO_COLLECTION", "initiatives_config")
    doc_id = os.environ.get("DOC_ID")
    doc_file = os.environ.get("DOC_FILE")

    if not all([mongo_cs, db_name, collection_name, doc_id, doc_file]):
        print("Missing required environment variables.", file=sys.stderr)
        return 1

    with open(doc_file, "r", encoding="utf-8") as f:
        doc = json.load(f)

    doc["_id"] = doc_id

    client = None
    try:
        client = MongoClient(mongo_cs, serverSelectionTimeoutMS=10000)
        collection = client[db_name][collection_name]
        result = collection.replace_one({"_id": doc_id}, doc, upsert=True)
        print(
            f"Upserted _id={doc_id} into {db_name}.{collection_name} "
            f"(matched={result.matched_count}, modified={result.modified_count}, upserted_id={result.upserted_id})"
        )
        return 0
    except Exception as exc:
        print(f"Error upserting _id={doc_id}: {type(exc).__name__}", file=sys.stderr)
        return 1
    finally:
        if client is not None:
            client.close()


if __name__ == "__main__":
    sys.exit(main())
