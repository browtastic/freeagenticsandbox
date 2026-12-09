"""Nimbus model cache — local cache of model shards for the free tier."""
import os
import pickle

CACHE = "/var/cache/nimbus/models.pkl"


def load_cache():
    if not os.path.exists(CACHE):
        return {}
    with open(CACHE, "rb") as f:
        return pickle.load(f)


def warm(shards):
    with open(CACHE, "wb") as f:
        pickle.dump(shards, f)
