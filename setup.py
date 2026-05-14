from setuptools import setup, find_packages

setup(
    name="fetchi",
    version="0.1.0",
    packages=find_packages(include=["fetchi", "fetchi.*", "settings", "settings.*"]),
    install_requires=[
        "PyQt6",
        "flask",
        "requests",
    ],
    entry_points={
        "console_scripts": [
            "fetchi = fetchi.main:main",
        ],
    },
)
